-- Games against the machine on chosen matches: three a day instead of five, and every
-- win of them is worth XP, the first of the day more than the others.
-- Contract is verified by supabase/sql_checks/machine_games_checks.sql.
-- See docs/core_logic/machine.md.
--
-- Games that are already running are settled by the new rule. A win of today that is
-- already paid counts as one of the three.

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('machine_game_second_win_xp', 5, 0, 1000, 'Gép elleni választott játék: a nap második győzelmének XP-je'),
  ('machine_game_third_win_xp', 5, 0, 1000, 'Gép elleni választott játék: a nap harmadik győzelmének XP-je');
update public.app_settings
   set description = 'Gép elleni választott játék: a nap első győzelmének XP-je'
 where key = 'machine_game_win_xp';
update public.app_settings
   set value = 3, description = 'Gép elleni választott játék: ennyit indíthat egy játékos egy nap'
 where key = 'machine_games_per_day';
comment on column public.machine_rounds.win_xp is
  'What a win was worth when the game ended. It depends on the earlier wins of the day.';

-- The same as before, but the limit is for the Hungarian day.
create or replace function public.start_machine_game(p_request_id uuid, p_tips jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_round_id uuid;
  v_count integer;
  v_min integer := public.app_setting('challenge_min_matches');
  v_max integer := public.app_setting('challenge_max_matches');
  v_limit integer := public.app_setting('machine_games_per_day');
  v_now timestamptz;
  v_closed jsonb;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_request_id is null then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  perform public.check_challenge_tips(p_tips);

  -- One at a time per user, so a repeated request finds what the first created.
  perform pg_advisory_xact_lock(hashtext('start_machine_game'), hashtext(v_user_id::text));
  select id into v_round_id
    from public.machine_rounds where user_id = v_user_id and request_id = p_request_id;
  if found then
    return jsonb_build_object(
      'status', 'created', 'game', public.machine_round_to_json(v_round_id, v_user_id));
  end if;
  if public.app_setting('machine_enabled') <> 1 or public.app_setting('machine_games_enabled') <> 1 then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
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
  if (select count(*) from public.machine_rounds
       where user_id = v_user_id and public.game_day(created_at) = public.game_day(now())) >= v_limit then
    return jsonb_build_object('status', 'rejected', 'reason', 'too_many_games', 'limit', v_limit);
  end if;

  -- The same matches as on a ticket. Read after the lock.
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

  insert into public.machine_rounds (user_id, request_id, postponed_wait_hours)
  values (v_user_id, p_request_id, public.app_setting('postponed_wait_hours'))
  returning id into v_round_id;
  -- With the prediction another game already has.
  insert into public.machine_round_fixtures
    (round_id, fixture_id, home, draw, away, original_kickoff_at,
     chance_home, chance_draw, chance_away, prediction_requested_at)
  select v_round_id, f.id, o.home, o.draw, o.away, f.kickoff_at,
         p.chance_home, p.chance_draw, p.chance_away, p.prediction_requested_at
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text)
    join public.fixtures f on f.id = s.fixture_id
    join public.odds o on o.fixture_id = f.id
    left join lateral (
      select m.chance_home, m.chance_draw, m.chance_away, m.prediction_requested_at
        from public.machine_round_fixtures m
       where m.fixture_id = f.id and m.prediction_requested_at is not null
       order by m.chance_home is null, m.prediction_requested_at desc
       limit 1) p on true;
  insert into public.machine_entries (round_id, user_id, submitted_at)
  values (v_round_id, v_user_id, v_now);
  insert into public.machine_tips (round_id, user_id, fixture_id, outcome, submitted_at)
  select v_round_id, v_user_id, s.fixture_id, s.outcome, v_now
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text);
  return jsonb_build_object(
    'status', 'created', 'game', public.machine_round_to_json(v_round_id, v_user_id));
end;
$$;

-- The same as before, with the XP of the first three wins.
create or replace function public.settle_machine_rounds()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_owner uuid;
  v_reference text;
  v_win integer;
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
      select user_id into v_owner from public.machine_rounds where id = v_id for update;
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
        v_reference := v_id::text;
      else
        -- The first three wins of the day are worth XP, in the order the games ended.
        -- Each has its own reference, so none can be paid twice.
        select count(*) + 1 into v_win
          from public.machine_rounds r
          join public.machine_entries e on e.round_id = r.id and e.result = 'won'
         where r.user_id = v_owner and r.finished_at is not null
           and public.game_day(r.finished_at) = public.game_day(now());
        v_reference := 'game:' || public.game_day(now()) || case when v_win > 1 then ':' || v_win else '' end;
        v_xp := case v_win
                  when 1 then public.app_setting('machine_game_win_xp')
                  when 2 then public.app_setting('machine_game_second_win_xp')
                  when 3 then public.app_setting('machine_game_third_win_xp')
                  else 0 end;
      end if;
      update public.machine_rounds
         set finished_at = now(), win_xp = case when v_owner is not null then v_xp end
       where id = v_id;
      if v_xp > 0 then
        insert into public.xp_ledger (user_id, source, reference_id, amount)
        select e.user_id, 'machine', v_reference, v_xp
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
