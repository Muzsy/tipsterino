-- Daily limits: two challenges to start instead of five, accepting stays unlimited and
-- a declined one gives its place back. In
-- the games against the machine on chosen matches only the first win of a day is worth XP.
-- Contract is verified by supabase/sql_checks/challenges_checks.sql and
-- machine_games_checks.sql. See docs/core_logic/challenges.md and machine.md.

update public.app_settings
   set value = 2, description = 'Kihívás: ennyit indíthat egy játékos egy nap'
 where key = 'challenges_per_day';
insert into public.app_settings (key, value, min_value, max_value, description) values
  ('challenge_declines_per_friend', 2, 1, 1000,
   'Kihívás: ennyi elutasítás után aznap már nem hívható ki ugyanaz a barát');
update public.app_settings
   set description = 'Gép elleni választott játék: az egy nap indított játékok első győzelmének XP-je'
 where key = 'machine_game_win_xp';
delete from public.app_settings
 where key in ('machine_game_second_win_xp', 'machine_game_third_win_xp');

-- How many challenges a player can still start on the Hungarian day. Expired
-- ones count too, and so does a rematch, but not what the friend declined.
create function public.challenges_left(p_user_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(0, public.app_setting('challenges_per_day') - count(*))::integer
    from public.challenges c
   where c.created_by = p_user_id and c.status <> 'declined'
     -- Narrows it down for the index; the day itself is decided below.
     and c.created_at > now() - interval '2 days'
     and public.game_day(c.created_at) = public.game_day(now());
$$;

-- The same for the caller.
create function public.get_challenges_left()
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  return public.challenges_left(auth.uid());
end;
$$;

revoke all on function public.challenges_left(uuid), public.get_challenges_left()
  from public, anon, authenticated, service_role;
grant execute on function public.get_challenges_left() to authenticated;

-- The same as before, but the limit is for the Hungarian day. A friend who declined
-- twice on a day cannot be challenged again by the same player until the next one:
--   declined_today   limit
create or replace function public.create_challenge(p_request_id uuid, p_friend_id uuid, p_tips jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_challenge public.challenges;
  v_count integer;
  v_min integer := public.app_setting('challenge_min_matches');
  v_max integer := public.app_setting('challenge_max_matches');
  v_limit integer := public.app_setting('challenges_per_day');
  v_now timestamptz;
  v_closed jsonb;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_request_id is null or p_friend_id is null then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  perform public.check_challenge_tips(p_tips);

  -- One at a time per user, so a repeated request finds what the first created.
  perform pg_advisory_xact_lock(hashtext('create_challenge'), hashtext(v_user_id::text));
  select * into v_challenge
    from public.challenges where created_by = v_user_id and request_id = p_request_id;
  if found then
    return jsonb_build_object(
      'status', 'created', 'challenge', public.challenge_to_json(v_challenge, v_user_id));
  end if;

  v_count := jsonb_array_length(p_tips);
  if v_count not between v_min and v_max then
    return jsonb_build_object(
      'status', 'rejected', 'reason', 'wrong_match_count', 'min', v_min, 'max', v_max);
  end if;
  if v_count <> (select count(distinct (tip ->> 'fixture_id')::bigint)
                   from jsonb_array_elements(p_tips) as tip) then
    return jsonb_build_object('status', 'rejected', 'reason', 'duplicate_fixture');
  end if;

  -- A block at the same moment either comes first and ends the friendship, or
  -- waits and then deletes the challenge.
  perform public.lock_user_pair(v_user_id, p_friend_id);
  if not exists (
    select 1 from public.friends f
     where f.status = 'accepted'
       and ((f.user_id = v_user_id and f.friend_id = p_friend_id)
         or (f.user_id = p_friend_id and f.friend_id = v_user_id))
  ) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_friends');
  end if;

  if (select count(*)
        from public.challenges c
        join public.challenge_participants p on p.challenge_id = c.id and p.user_id = p_friend_id
       where c.created_by = v_user_id and c.status = 'declined'
         and c.created_at > now() - interval '2 days'
         and public.game_day(c.created_at) = public.game_day(now()))
     >= public.app_setting('challenge_declines_per_friend') then
    return jsonb_build_object('status', 'rejected', 'reason', 'declined_today',
                              'limit', public.app_setting('challenge_declines_per_friend'));
  end if;

  if public.challenges_left(v_user_id) = 0 then
    return jsonb_build_object(
      'status', 'rejected', 'reason', 'too_many_challenges', 'limit', v_limit);
  end if;

  -- The same matches as on a ticket. Read after the locks.
  v_now := clock_timestamp();
  select jsonb_agg(s.fixture_id) into v_closed
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text)
    left join public.fixtures f on f.id = s.fixture_id
    left join public.leagues l on l.id = f.league_id
    left join public.odds o on o.fixture_id = f.id
   where (l.is_enabled and f.status = 'NS'
          and v_now < f.kickoff_at - make_interval(mins => public.app_setting('bet_close_minutes'))
          and v_now < o.synced_at + make_interval(hours => public.app_setting('odds_stale_hours')))
         is not true;
  if v_closed is not null then
    return jsonb_build_object(
      'status', 'rejected', 'reason', 'matches_unavailable', 'fixture_ids', v_closed);
  end if;

  insert into public.challenges (created_by, request_id, postponed_wait_hours)
  values (v_user_id, p_request_id, public.app_setting('postponed_wait_hours'))
  returning * into v_challenge;
  insert into public.challenge_participants (challenge_id, user_id, side, joined_at) values
    (v_challenge.id, v_user_id, 1, now()),
    (v_challenge.id, p_friend_id, 2, null);
  insert into public.challenge_fixtures
    (challenge_id, fixture_id, home, draw, away, original_kickoff_at)
  select v_challenge.id, f.id, o.home, o.draw, o.away, f.kickoff_at
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text)
    join public.fixtures f on f.id = s.fixture_id
    join public.odds o on o.fixture_id = f.id;
  insert into public.challenge_tips (challenge_id, user_id, fixture_id, outcome, submitted_at)
  select v_challenge.id, v_user_id, s.fixture_id, s.outcome, v_now
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text);
  perform public.add_match_questions(p_challenge_id => v_challenge.id);
  perform public.add_challenge_event(p_friend_id, 'invited', v_challenge.id);

  return jsonb_build_object(
    'status', 'created', 'challenge', public.challenge_to_json(v_challenge, v_user_id));
end;
$$;

-- The same as before, with XP for one win a day.
create or replace function public.settle_machine_rounds()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_owner uuid;
  v_started_at timestamptz;
  v_xp integer;
  v_finished integer := 0;
  v_failed integer := 0;
begin
  perform pg_advisory_xact_lock(hashtext('settle_machine_rounds'));
  for v_id in
    select id from public.machine_rounds
     where finished_at is null and now() >= public.machine_round_closes_at(id)
     order by week, created_at
  loop
    begin
      select user_id, created_at into v_owner, v_started_at from public.machine_rounds where id = v_id for update;
      -- Without a tip nobody waits for the results.
      if exists (select 1 from public.machine_entries where round_id = v_id) then
        update public.machine_round_fixtures mf
           set result = x.result
          from (
            select f.id, public.match_result(
                     f,
                     o.original_kickoff_at + make_interval(hours => r.postponed_wait_hours),
                     (select max(t.submitted_at) from public.machine_tips t
                       where t.round_id = v_id and t.fixture_id = f.id)
                   ) as result
              from public.machine_round_fixtures o
              join public.machine_rounds r on r.id = o.round_id
              join public.fixtures f on f.id = o.fixture_id
             where o.round_id = v_id and o.result is null
          ) x
         where mf.round_id = v_id and mf.fixture_id = x.id and x.result is not null;
        continue when exists (
          select 1 from public.machine_round_fixtures where round_id = v_id and result is null);
      end if;

      update public.machine_entries e
         set result = (
           select case when p.mine > p.machine then 'won' when p.mine < p.machine then 'lost' else 'draw' end
             from public.machine_points(e.round_id, e.user_id) p)
       where e.round_id = v_id;
      if v_owner is null then
        v_xp := public.app_setting('machine_win_xp');
      else
        -- Only the first win of the games started on the same day is worth XP.
        v_xp := case when exists (
                  select 1
                    from public.machine_rounds r
                    join public.machine_entries e on e.round_id = r.id and e.result = 'won'
                   where r.user_id = v_owner and r.finished_at is not null
                     and public.game_day(r.created_at) = public.game_day(v_started_at))
                then 0 else public.app_setting('machine_game_win_xp') end;
      end if;
      update public.machine_rounds
         set finished_at = now(), win_xp = case when v_owner is not null then v_xp end
       where id = v_id;
      if v_xp > 0 then
        insert into public.xp_ledger (user_id, source, reference_id, amount)
        select e.user_id, 'machine', v_id::text, v_xp
          from public.machine_entries e
         where e.round_id = v_id and e.result = 'won'
         order by e.user_id
        on conflict do nothing;
      end if;
      insert into public.user_events (user_id, type, code, amount, payload)
      select e.user_id, 'machine', e.result, case when e.result = 'won' then nullif(v_xp, 0) end,
             jsonb_build_object('round_id', v_id)
               || case when v_owner is null then '{}'::jsonb else jsonb_build_object('game_id', v_id) end
        from public.machine_entries e
       where e.round_id = v_id;
      v_finished := v_finished + 1;
    exception when others then
      v_failed := v_failed + 1;
      raise warning 'machine round % was not closed: % (%)', v_id, sqlerrm, sqlstate;
    end;
  end loop;
  return jsonb_build_object('finished', v_finished, 'failed', v_failed);
end;
$$;

-- The same as before, but a challenge is not offered once those of today are used up.
create or replace function public.get_home_highlights()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_since timestamptz := now() - interval '48 hours';
  v_has_badges boolean;
  v_has_machine boolean;
  v_has_question boolean;
  v_has_teams boolean;
  v_facts jsonb := '[]'::jsonb;
  v_fact jsonb;
  v_team jsonb;
  v_waiting integer;
  v_running integer;
  v_open integer;
  v_open_place text;
  v_hits integer;
  v_streak integer;
  v_question_streak integer := 0;
  v_best numeric;
  v_xp bigint;
  v_level integer;
  v_level_part numeric;
  v_badge_code text;
  v_badge_missing bigint;
  v_badge_part numeric;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('home_highlights_enabled') <> 1 then
    return '[]'::jsonb;
  end if;
  v_has_badges := public.app_setting('badges_enabled') = 1;
  v_has_machine := public.app_setting('machine_enabled') = 1;
  v_has_question := public.app_setting('daily_question_enabled') = 1;
  v_has_teams := public.app_setting('teams_enabled') = 1;

  -- 1. Happening now, the games with others first.
  select count(*) filter (where c.status = 'invited' and p.joined_at is null
                            and now() < public.challenge_closes_at(c.id)),
         count(*) filter (where c.status = 'accepted')
    into v_waiting, v_running
    from public.challenge_participants p
    join public.challenges c on c.id = p.challenge_id
   where p.user_id = v_user_id and c.closed_at is null;

  if v_has_teams then
    -- Once the first match has a result, and while the team is not behind.
    select public.team_match_result(m, s.team_id) into v_team
      from public.team_members b
      join public.team_match_sides s on s.team_id = b.team_id
      join public.team_matches m on m.id = s.match_id and m.finished_at is null
     where b.user_id = v_user_id and b.left_at is null
       and exists (select 1 from public.team_round_fixtures f
                    where f.round_id = s.round_id and f.result <> 'void')
     limit 1;
  end if;

  -- The place is where the app opens them.
  select count(distinct o.fixture_id), min(o.place) into v_open, v_open_place
    from (
      select t.fixture_id, '1_tickets' as place
        from public.tickets k join public.ticket_tips t on t.ticket_id = k.id
       where k.user_id = v_user_id and k.status = 'open' and t.status = 'open'
      union all
      select t.fixture_id, '3_machine'
        from public.machine_entries e
        join public.machine_tips t on t.round_id = e.round_id and t.user_id = e.user_id
        join public.machine_round_fixtures m on m.round_id = t.round_id and m.fixture_id = t.fixture_id
       where e.user_id = v_user_id and v_has_machine and e.result is null and m.result is null
      union all
      select t.fixture_id, '2_team'
        from public.team_entries e
        join public.team_tips t on t.round_id = e.round_id and t.user_id = e.user_id
        join public.team_round_fixtures m on m.round_id = t.round_id and m.fixture_id = t.fixture_id
       where e.user_id = v_user_id and v_has_teams and m.result is null
    ) o;

  if v_waiting > 0 then
    v_facts := v_facts || jsonb_build_object('kind', 'challenges_waiting', 'value', v_waiting);
  elsif (v_team ->> 'my_points')::numeric > 0
        and (v_team ->> 'my_points')::numeric >= (v_team ->> 'their_points')::numeric then
    v_facts := v_facts || jsonb_build_object(
      'kind', 'team_score', 'value', v_team -> 'my_points', 'other', v_team -> 'their_points');
  elsif v_running > 0 then
    v_facts := v_facts || jsonb_build_object('kind', 'challenges_running', 'value', v_running);
  elsif v_open > 0 then
    v_facts := v_facts || jsonb_build_object(
      'kind', 'open_tips', 'value', v_open, 'code', substr(v_open_place, 3));
  end if;

  -- 2. A success of the last two days, a game with others before a ticket.
  select s.fact into v_fact
    from (
      select 1 as place, c.closed_at as at,
             jsonb_build_object('kind', 'challenge_won', 'id', c.id) as fact
        from public.challenge_participants p
        join public.challenges c on c.id = p.challenge_id and c.winner_side = p.side
       where p.user_id = v_user_id and c.closed_at > v_since
      union all
      select 1, r.finished_at, jsonb_build_object('kind', 'team_won')
        from public.team_entries e
        join public.team_match_sides s on s.round_id = e.round_id and s.team_id = e.team_id
        join public.team_matches m on m.id = s.match_id and m.winner_side = s.side
        join public.team_rounds r on r.id = e.round_id
       where e.user_id = v_user_id and v_has_teams and r.finished_at > v_since
      union all
      select 1, r.finished_at, jsonb_build_object('kind', 'machine_won')
        from public.machine_entries e
        join public.machine_rounds r on r.id = e.round_id
       where e.user_id = v_user_id and v_has_machine and e.result = 'won' and r.finished_at > v_since
      union all
      select 2, b.earned_at, jsonb_build_object('kind', 'badge_earned', 'code', b.badge_code)
        from public.user_badges b
       where b.user_id = v_user_id and v_has_badges and b.earned_at > v_since
      union all
      select 3, k.settled_at, jsonb_build_object('kind', 'ticket_won', 'value', k.payout, 'id', k.id)
        from public.tickets k
       where k.user_id = v_user_id and k.status = 'won' and k.settled_at > v_since
    ) s
   order by s.place, s.at desc
   limit 1;
  if v_fact is not null then
    v_facts := v_facts || v_fact;
  end if;

  -- 3. A streak, the longer one.
  with decided as (
    select d.*, count(*) filter (where not d.is_hit)
             over (order by d.kickoff_at desc, d.fixture_id desc) as misses_since
      from public.decided_tips(v_user_id) d
  )
  select count(*) filter (where is_hit), count(*) filter (where misses_since = 0),
         max(odds) filter (where is_hit)
    into v_hits, v_streak, v_best
    from decided;
  if v_has_question then
    v_question_streak := public.daily_question_streak(v_user_id);
  end if;
  if greatest(v_streak, v_question_streak) >= 2 then
    v_facts := v_facts || case when v_streak >= v_question_streak
      then jsonb_build_object('kind', 'hit_streak', 'value', v_streak)
      else jsonb_build_object('kind', 'question_streak', 'value', v_question_streak) end;
  end if;

  -- 4. Close to a level or to a badge, the closer one.
  v_xp := public.total_xp(v_user_id);
  v_level := public.xp_level(v_xp);
  v_level_part := (v_xp - public.xp_for_level(v_level))::numeric
                  / (public.xp_for_level(v_level + 1) - public.xp_for_level(v_level));
  if v_has_badges then
    select b.code, b.threshold - g.progress as missing, g.progress::numeric / b.threshold as part
      into v_badge_code, v_badge_missing, v_badge_part
      from public.badges b
      cross join lateral (select public.badge_progress(b, v_user_id) as progress) g
     where b.is_enabled
       and (b.requires_setting is null or public.app_setting(b.requires_setting) = 1)
       and g.progress < b.threshold and g.progress >= 0.7 * b.threshold
       and not exists (select 1 from public.user_badges u
                        where u.user_id = v_user_id and u.badge_code = b.code)
     order by part desc, b.sort_order
     limit 1;
  end if;
  if v_badge_part >= v_level_part then
    v_facts := v_facts || jsonb_build_object(
      'kind', 'badge_near', 'value', v_badge_missing, 'code', v_badge_code);
  elsif v_level_part >= 0.7 then
    v_facts := v_facts || jsonb_build_object(
      'kind', 'level_near', 'value', public.xp_for_level(v_level + 1) - v_xp, 'other', v_level + 1);
  end if;

  -- 5. Lasting facts in a new order every day, so that the card changes.
  select v_facts || coalesce(jsonb_agg(jsonb_build_object('kind', l.kind, 'value', l.value)
                                       order by md5(l.kind || public.game_day(now())::text)), '[]'::jsonb)
    into v_facts
    from (
      select 'best_odds' as kind, v_best as value
      union all
      select 'hits', nullif(v_hits, 0)
      union all
      select 'challenge_wins', nullif(count(*), 0)
        from public.challenge_participants p
        join public.challenges c on c.id = p.challenge_id and c.winner_side = p.side
       where p.user_id = v_user_id
      union all
      select 'machine_wins', nullif(count(*), 0)
        from public.machine_entries e
       where e.user_id = v_user_id and v_has_machine and e.result = 'won'
      union all
      select 'badges', nullif(count(*), 0)
        from public.user_badges b where b.user_id = v_user_id and v_has_badges
    ) l
   where l.value is not null;

  -- 6. Things to do, for who has little to show yet.
  if v_has_machine and (exists (
       select 1 from public.machine_rounds r
        where r.week is not null and r.finished_at is null and now() < public.machine_round_closes_at(r.id)
          and not exists (select 1 from public.machine_entries e
                           where e.round_id = r.id and e.user_id = v_user_id))
     or public.app_setting('machine_games_enabled') = 1 and not exists (
       select 1 from public.machine_rounds r where r.user_id = v_user_id and r.finished_at is null)
        and (select count(*) from public.machine_rounds r
              where r.user_id = v_user_id and public.game_day(r.created_at) = public.game_day(now()))
            < public.app_setting('machine_games_per_day')) then
    v_facts := v_facts || '{"kind": "do_machine"}'::jsonb;
  end if;
  if not exists (select 1 from public.friends f
                  where f.status = 'accepted' and v_user_id in (f.user_id, f.friend_id)) then
    v_facts := v_facts || '{"kind": "do_friend"}'::jsonb;
  elsif v_running + v_waiting = 0 and public.challenges_left(v_user_id) > 0 then
    v_facts := v_facts || '{"kind": "do_challenge"}'::jsonb;
  end if;
  -- Always true, so there are three for everybody.
  return v_facts || '[{"kind": "do_tip"}, {"kind": "do_task"}]'::jsonb;
end;
$$;
