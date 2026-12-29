-- The profile card at the top of the front page: what is most interesting about
-- the player right now. Reads only what is already stored.
-- Contract is verified by supabase/sql_checks/home_highlights_checks.sql.
-- See docs/core_logic/home_highlights.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('home_highlights_enabled', 0, 0, 2,
   'Profilkártya a kezdőlap tetején (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);

-- Every match a player tipped on and that is decided, from tickets, challenges,
-- the machine and team matches. The same match counts once. Like for the tasks,
-- different outcomes on one match are no hit. Void tips are left out.
create function public.decided_tips(p_user_id uuid)
returns table (fixture_id bigint, kickoff_at timestamptz, odds numeric, is_hit boolean)
language sql
stable
security definer
set search_path = ''
as $$
  with tips as (
    select t.fixture_id, t.original_kickoff_at as kickoff_at, t.outcome, t.odds, t.status = 'won' as is_won
      from public.tickets k
      join public.ticket_tips t on t.ticket_id = k.id
     where k.user_id = p_user_id and t.status in ('won', 'lost')
    union all
    select t.fixture_id, m.original_kickoff_at, t.outcome,
           case t.outcome when 'home' then m.home when 'draw' then m.draw else m.away end,
           t.outcome = m.result
      from public.challenge_tips t
      join public.challenge_participants p on p.challenge_id = t.challenge_id and p.user_id = t.user_id
      join public.challenges c on c.id = t.challenge_id and c.status in ('accepted', 'finished')
      join public.challenge_fixtures m on m.challenge_id = t.challenge_id and m.fixture_id = t.fixture_id
     where p.user_id = p_user_id and m.result <> 'void'
    union all
    select t.fixture_id, m.original_kickoff_at, t.outcome,
           case t.outcome when 'home' then m.home when 'draw' then m.draw else m.away end,
           t.outcome = m.result
      from public.machine_entries e
      join public.machine_tips t on t.round_id = e.round_id and t.user_id = e.user_id
      join public.machine_round_fixtures m on m.round_id = t.round_id and m.fixture_id = t.fixture_id
     where e.user_id = p_user_id and m.result <> 'void'
    union all
    select t.fixture_id, m.original_kickoff_at, t.outcome,
           case t.outcome when 'home' then m.home when 'draw' then m.draw else m.away end,
           t.outcome = m.result
      from public.team_entries e
      join public.team_tips t on t.round_id = e.round_id and t.user_id = e.user_id
      join public.team_round_fixtures m on m.round_id = t.round_id and m.fixture_id = t.fixture_id
     where e.user_id = p_user_id and m.result <> 'void'
  )
  select t.fixture_id, min(t.kickoff_at), max(t.odds),
         count(distinct t.outcome) = 1 and bool_or(t.is_won)
    from tips t
   group by t.fixture_id;
$$;

-- Up to one fact of each of the first four groups, then lasting ones, then things
-- to do. The app shows the first three it knows. Only good or neutral facts: a
-- lost tip or a broken streak never appears.
create function public.get_home_highlights()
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
  if v_has_machine and exists (
       select 1 from public.machine_rounds r
        where r.finished_at is null and now() < public.machine_round_closes_at(r.id)
          and not exists (select 1 from public.machine_entries e
                           where e.round_id = r.id and e.user_id = v_user_id)) then
    v_facts := v_facts || '{"kind": "do_machine"}'::jsonb;
  end if;
  if not exists (select 1 from public.friends f
                  where f.status = 'accepted' and v_user_id in (f.user_id, f.friend_id)) then
    v_facts := v_facts || '{"kind": "do_friend"}'::jsonb;
  elsif v_running + v_waiting = 0 then
    v_facts := v_facts || '{"kind": "do_challenge"}'::jsonb;
  end if;
  -- Always true, so there are three for everybody.
  return v_facts || '[{"kind": "do_tip"}, {"kind": "do_task"}]'::jsonb;
end;
$$;

revoke all on function public.decided_tips(uuid), public.get_home_highlights()
  from public, anon, authenticated, service_role;
grant execute on function public.get_home_highlights() to authenticated;
