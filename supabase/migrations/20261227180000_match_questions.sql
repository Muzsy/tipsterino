-- Match questions: one or two questions about the matches of a challenge and of
-- the weekly team match. A right answer is worth a point, so it often decides a
-- tie. The kinds and the right answers are those of the daily question.
-- Contract is verified by supabase/sql_checks/match_questions_checks.sql.
-- See docs/core_logic/match_questions.md.
--
-- Switched off at first: running challenges and rounds keep the questions they have.

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('match_questions', 0, 0, 3, 'Meccskérdések száma egy kihívásban és csapatmeccsen (0 = ki, javasolt: 2)'),
  ('match_question_points', 1, 1, 10, 'Meccskérdés: ennyi pontot ér a helyes válasz');

create table public.match_questions (
  id bigint generated always as identity primary key,
  -- Where it is asked: exactly one of the two.
  challenge_id uuid references public.challenges (id) on delete cascade,
  team_round_id uuid references public.team_rounds (id) on delete cascade,
  fixture_id bigint not null references public.fixtures (id),
  kind text not null check (kind in (
    'first_half_goal', 'both_score', 'three_goals',
    'more_shots_on', 'more_corners', 'ten_corners')),
  -- Rule at the time of asking; later setting changes do not apply.
  points numeric(8, 2) not null check (points > 0),
  status text not null default 'open' check (status in ('open', 'settled', 'void')),
  correct_answer text,
  constraint match_questions_one_place check (num_nonnulls(challenge_id, team_round_id) = 1),
  constraint match_questions_answer_when_settled
    check ((status = 'settled') = (correct_answer is not null))
);

create index match_questions_challenge_idx on public.match_questions (challenge_id);
create index match_questions_team_round_idx on public.match_questions (team_round_id);

create table public.match_question_answers (
  question_id bigint not null references public.match_questions (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  answer text not null,
  answered_at timestamptz not null default now(),
  primary key (question_id, user_id)
);

create index match_question_answers_user_idx on public.match_question_answers (user_id);

alter table public.match_questions enable row level security;
alter table public.match_question_answers enable row level security;
revoke all on table public.match_questions, public.match_question_answers
  from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Asking
-- ---------------------------------------------------------------------------

-- What can be asked about a match of the league: goals always, the rest only if
-- the source has lately had such details of the league.
create function public.question_kinds(p_league_id integer, p_now timestamptz)
returns setof text
language sql
stable
security definer
set search_path = ''
as $$
  with known as (
    select coalesce(bool_or(d.halftime_home is not null), false) as halftime,
           coalesce(bool_or(d.statistics is not null), false) as statistics
      from public.fixture_details d
      join public.fixtures g on g.id = d.fixture_id
     where public.app_setting('match_data_enabled') = 1
       and g.league_id = p_league_id
       and g.kickoff_at > p_now - interval '60 days'
  )
  select k.kind
    from known
    cross join lateral (
      values ('both_score', true), ('three_goals', true), ('first_half_goal', known.halftime),
             ('more_shots_on', known.statistics), ('more_corners', known.statistics),
             ('ten_corners', known.statistics)) as k (kind, is_known)
   where k.is_known;
$$;

-- The same as before, with the kinds in question_kinds().
create or replace function public.open_daily_question(p_now timestamptz default now())
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_day record;
  v_fixture record;
begin
  if public.app_setting('daily_question_enabled') <> 1 then
    return;
  end if;
  select * into v_day from public.period_bounds('day', p_now);

  select f.id, f.league_id, f.kickoff_at into v_fixture
    from public.fixtures f
    join public.leagues l on l.id = f.league_id and l.is_enabled
   where f.status = 'NS'
     and f.kickoff_at > p_now + interval '1 hour'
     and f.kickoff_at < v_day.ends_at
     and not exists (
       select 1 from public.daily_questions q
        where q.day = (v_day.starts_at at time zone 'Europe/Budapest')::date)
   order by l.sort_order, f.kickoff_at desc, f.id
   limit 1;
  if not found then
    return;
  end if;

  -- The kind not asked for the longest time.
  insert into public.daily_questions (day, fixture_id, kind, closes_at)
  select (v_day.starts_at at time zone 'Europe/Budapest')::date, v_fixture.id, k.kind,
         v_fixture.kickoff_at
    from public.question_kinds(v_fixture.league_id, p_now) as k (kind)
   order by (select max(q.day) from public.daily_questions q where q.kind = k.kind) nulls first,
            md5(k.kind || v_fixture.id::text)
   limit 1
  on conflict (day) do nothing;
end;
$$;

-- Random questions, each about another match and of another kind.
create function public.add_match_questions(p_challenge_id uuid default null, p_team_round_id uuid default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  for i in 1..public.app_setting('match_questions') loop
    insert into public.match_questions (challenge_id, team_round_id, fixture_id, kind, points)
    select p_challenge_id, p_team_round_id, f.id, k.kind, public.app_setting('match_question_points')
      from (select fixture_id from public.challenge_fixtures where challenge_id = p_challenge_id
            union all
            select fixture_id from public.team_round_fixtures where round_id = p_team_round_id) x
      join public.fixtures f on f.id = x.fixture_id
      cross join lateral public.question_kinds(f.league_id, now()) as k (kind)
     where not exists (
       select 1 from public.match_questions q
        where (q.challenge_id = p_challenge_id or q.team_round_id = p_team_round_id)
          and (q.fixture_id = f.id or q.kind = k.kind))
     order by random()
     limit 1;
  end loop;
end;
$$;

-- ---------------------------------------------------------------------------
-- Reading and answering
-- ---------------------------------------------------------------------------
create function public.match_question_to_json(p_question public.match_questions, p_viewer uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', p_question.id,
    'kind', p_question.kind,
    'options', to_jsonb(public.daily_question_options(p_question.kind)),
    'fixture_id', p_question.fixture_id,
    'points', p_question.points,
    'status', p_question.status,
    'correct_answer', p_question.correct_answer,
    'my_answer', (select a.answer from public.match_question_answers a
                   where a.question_id = p_question.id and a.user_id = p_viewer));
$$;

-- Gives or changes the caller's answer, as long as tips can be changed. Returns
-- whether it was saved.
create function public.answer_match_question(p_question_id bigint, p_answer text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_question public.match_questions;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  -- The lock makes settling wait for the answer.
  select * into v_question from public.match_questions where id = p_question_id for share;
  if not found or not (
    exists (select 1
              from public.challenges c
             where c.id = v_question.challenge_id
               and c.status in ('invited', 'accepted')
               and public.challenge_to_json(c, v_user_id) is not null)
    or exists (select 1
                 from public.team_members m
                where v_question.team_round_id is not null
                  and public.app_setting('teams_enabled') = 1
                  and m.user_id = v_user_id and m.left_at is null
                  and public.can_tip_for_team(v_question.team_round_id, m.team_id, v_user_id))
  ) then
    return false;
  end if;
  if p_answer is null or p_answer <> all (public.daily_question_options(v_question.kind)) then
    raise exception 'invalid_answer' using errcode = '22023';
  end if;
  if v_question.status <> 'open' or clock_timestamp() >= coalesce(
       public.challenge_closes_at(v_question.challenge_id),
       public.team_round_closes_at(v_question.team_round_id)) then
    return false;
  end if;

  insert into public.match_question_answers (question_id, user_id, answer, answered_at)
  values (p_question_id, v_user_id, p_answer, clock_timestamp())
  on conflict (question_id, user_id) do update
    set answer = excluded.answer, answered_at = excluded.answered_at;
  return true;
end;
$$;

-- ---------------------------------------------------------------------------
-- Settling
-- ---------------------------------------------------------------------------

-- Decides the open questions once the result of their match is recorded. Void with
-- a void match, after an answer that came too late, and when the details are
-- still missing six hours after the kickoff.
create function public.settle_match_questions(p_challenge_id uuid default null, p_team_round_id uuid default null)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.match_questions q
     set status = case when d.answer is not null then 'settled' else 'void' end,
         correct_answer = d.answer
    from (
      select o.id, v.is_void or now() >= f.kickoff_at + interval '6 hours' as is_over,
             case when not v.is_void then public.daily_question_result(o.kind, o.fixture_id) end as answer
        from public.match_questions o
        join public.fixtures f on f.id = o.fixture_id
        left join public.challenge_fixtures cf
          on cf.challenge_id = o.challenge_id and cf.fixture_id = o.fixture_id
        left join public.team_round_fixtures rf
          on rf.round_id = o.team_round_id and rf.fixture_id = o.fixture_id
        cross join lateral (
          select coalesce(cf.result, rf.result) = 'void'
                 or exists (select 1 from public.match_question_answers a
                             where a.question_id = o.id and a.answered_at >= f.kickoff_at) as is_void) v
       where o.status = 'open'
         and (o.challenge_id = p_challenge_id or o.team_round_id = p_team_round_id)
         and coalesce(cf.result, rf.result) is not null
    ) d
   where q.id = d.id and (d.answer is not null or d.is_over);
$$;

-- ---------------------------------------------------------------------------
-- Challenges and team matches with questions. Unchanged but for the marked parts.
-- ---------------------------------------------------------------------------

-- A hit is worth its odds, a right answer the points of its question.
create or replace function public.challenge_points(p_challenge_id uuid, p_side smallint)
returns numeric
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(sum(case cf.result when 'home' then cf.home when 'draw' then cf.draw else cf.away end), 0)
         + coalesce((
             select sum(q.points)
               from public.challenge_participants me
               join public.match_questions q on q.challenge_id = me.challenge_id
               join public.match_question_answers a
                 on a.question_id = q.id and a.user_id = me.user_id and a.answer = q.correct_answer
              where me.challenge_id = p_challenge_id and me.side = p_side), 0)
    from public.challenge_participants p
    join public.challenge_tips t on t.challenge_id = p.challenge_id and t.user_id = p.user_id
    join public.challenge_fixtures cf
      on cf.challenge_id = t.challenge_id and cf.fixture_id = t.fixture_id and cf.result = t.outcome
   where p.challenge_id = p_challenge_id and p.side = p_side;
$$;

-- New: questions.
create or replace function public.challenge_to_json(p_challenge public.challenges, p_viewer uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', p_challenge.id,
    -- An invitation is over when its first match closes, not at the next run.
    'status', case when p_challenge.status = 'invited' and now() >= s.closes_at
                then 'expired' else p_challenge.status end,
    'is_challenger', me.side = 1,
    'created_at', p_challenge.created_at,
    'closes_at', s.closes_at,
    'closed_at', p_challenge.closed_at,
    'opponent', jsonb_build_object(
      'id', o.id, 'nickname', o.nickname, 'avatar_key', o.avatar_key),
    'result', case when p_challenge.status = 'finished' then
      case when p_challenge.winner_side is null then 'draw'
           when p_challenge.winner_side = me.side then 'won' else 'lost' end end,
    'my_points', public.challenge_points(p_challenge.id, me.side),
    'their_points', public.challenge_points(p_challenge.id, them.side),
    -- Finished challenges of the two users against each other.
    'record', (
      select jsonb_build_object(
               'won', count(*) filter (where c.winner_side = a.side),
               'lost', count(*) filter (where c.winner_side = b.side),
               'draw', count(*) filter (where c.winner_side is null))
        from public.challenge_participants a
        join public.challenge_participants b
          on b.challenge_id = a.challenge_id and b.side <> a.side and b.user_id = them.user_id
        join public.challenges c on c.id = a.challenge_id and c.status = 'finished'
       where a.user_id = p_viewer),
    'matches', (
      select jsonb_agg(
               jsonb_build_object(
                 'fixture_id', f.id,
                 'league_name', l.name,
                 'home_team', f.home_team,
                 'away_team', f.away_team,
                 'kickoff_at', f.kickoff_at,
                 'home_goals', f.home_goals,
                 'away_goals', f.away_goals,
                 'odds_home', cf.home,
                 'odds_draw', cf.draw,
                 'odds_away', cf.away,
                 'result', cf.result,
                 'my_outcome', mine.outcome,
                 -- Only once nobody can change a tip any more and the match has
                 -- started. This is the only place that gives it away.
                 'their_outcome', case
                   when now() >= s.closes_at and (now() >= f.kickoff_at or cf.result is not null)
                   then theirs.outcome end
               )
               order by f.kickoff_at, f.id)
        from public.challenge_fixtures cf
        join public.fixtures f on f.id = cf.fixture_id
        join public.leagues l on l.id = f.league_id
        left join public.challenge_tips mine
          on mine.challenge_id = cf.challenge_id and mine.fixture_id = cf.fixture_id
         and mine.user_id = p_viewer
        left join public.challenge_tips theirs
          on theirs.challenge_id = cf.challenge_id and theirs.fixture_id = cf.fixture_id
         and theirs.user_id = them.user_id
       where cf.challenge_id = p_challenge.id),
    'questions', (
      select coalesce(jsonb_agg(
               public.match_question_to_json(q, p_viewer) || jsonb_build_object(
                 -- Hidden as long as the tips are.
                 'their_answer', case
                   when now() >= s.closes_at and (now() >= f.kickoff_at or q.status <> 'open')
                   then (select a.answer from public.match_question_answers a
                          where a.question_id = q.id and a.user_id = them.user_id) end)
               order by f.kickoff_at, q.id), '[]'::jsonb)
        from public.match_questions q
        join public.fixtures f on f.id = q.fixture_id
       where q.challenge_id = p_challenge.id)
  )
  from public.challenge_participants me
  join public.challenge_participants them
    on them.challenge_id = me.challenge_id and them.side <> me.side
  -- The view leaves out blocked pairs.
  join public.public_profiles o on o.id = them.user_id
  cross join lateral (select public.challenge_closes_at(p_challenge.id) as closes_at) s
  where me.challenge_id = p_challenge.id and me.user_id = p_viewer;
$$;

-- New: add_match_questions().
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

  if (select count(*) from public.challenges
       where created_by = v_user_id and created_at > now() - interval '24 hours') >= v_limit then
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
          and v_now < o.updated_at + make_interval(hours => public.app_setting('odds_stale_hours')))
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

-- New: the questions have to be settled too.
create or replace function public.settle_challenges()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_created_by uuid;
  v_xp integer := public.app_setting('challenge_win_xp');
  v_points_1 numeric;
  v_points_2 numeric;
  v_winner smallint;
  v_expired integer := 0;
  v_finished integer := 0;
  v_failed integer := 0;
begin
  perform pg_advisory_xact_lock(hashtext('settle_challenges'));

  for v_id, v_created_by in
    update public.challenges c
       set status = 'expired', closed_at = now()
     where c.status = 'invited' and now() >= public.challenge_closes_at(c.id)
    returning c.id, c.created_by
  loop
    perform public.add_challenge_event(v_created_by, 'expired', v_id);
    v_expired := v_expired + 1;
  end loop;

  for v_id in select id from public.challenges where status = 'accepted' order by id
  loop
    begin
      perform 1 from public.challenges where id = v_id and status = 'accepted' for update;
      continue when not found;

      update public.challenge_fixtures cf
         set result = r.result
        from (
          select f.id, public.match_result(
                   f,
                   x.original_kickoff_at + make_interval(hours => c.postponed_wait_hours),
                   (select max(t.submitted_at) from public.challenge_tips t
                     where t.challenge_id = v_id and t.fixture_id = f.id)
                 ) as result
            from public.challenge_fixtures x
            join public.challenges c on c.id = x.challenge_id
            join public.fixtures f on f.id = x.fixture_id
           where x.challenge_id = v_id and x.result is null
        ) r
       where cf.challenge_id = v_id and cf.fixture_id = r.id and r.result is not null;
      continue when exists (
        select 1 from public.challenge_fixtures where challenge_id = v_id and result is null);
      perform public.settle_match_questions(p_challenge_id => v_id);
      continue when exists (
        select 1 from public.match_questions where challenge_id = v_id and status = 'open');

      v_points_1 := public.challenge_points(v_id, 1::smallint);
      v_points_2 := public.challenge_points(v_id, 2::smallint);
      v_winner := case when v_points_1 > v_points_2 then 1 when v_points_2 > v_points_1 then 2 end;
      update public.challenges
         set status = 'finished', closed_at = now(), winner_side = v_winner
       where id = v_id;

      if v_xp > 0 then
        insert into public.xp_ledger (user_id, source, reference_id, amount)
        select user_id, 'challenge', v_id::text, v_xp
          from public.challenge_participants where challenge_id = v_id and side = v_winner
        on conflict do nothing;
      end if;
      perform public.add_challenge_event(
                p.user_id,
                case when v_winner is null then 'draw' when p.side = v_winner then 'won' else 'lost' end,
                v_id,
                case when p.side = v_winner then v_xp end)
         from public.challenge_participants p where p.challenge_id = v_id;
      v_finished := v_finished + 1;
    exception when others then
      v_failed := v_failed + 1;
      raise warning 'challenge % was not closed: % (%)', v_id, sqlerrm, sqlstate;
    end;
  end loop;

  return jsonb_build_object('expired', v_expired, 'finished', v_finished, 'failed', v_failed);
end;
$$;

-- New: a right answer is worth the points of its question. Only with tips.
create or replace function public.team_round_scores(p_round_id uuid)
returns table (user_id uuid, team_id uuid, points numeric, hits bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select e.user_id, e.team_id,
         coalesce(sum(case rf.result when 'home' then rf.home when 'draw' then rf.draw else rf.away end), 0)
         + coalesce((
             select sum(q.points)
               from public.match_questions q
               join public.match_question_answers a
                 on a.question_id = q.id and a.user_id = e.user_id and a.answer = q.correct_answer
              where q.team_round_id = p_round_id), 0),
         count(rf.fixture_id)
    from public.team_entries e
    join public.team_tips t on t.round_id = e.round_id and t.user_id = e.user_id
    left join public.team_round_fixtures rf
      on rf.round_id = t.round_id and rf.fixture_id = t.fixture_id and rf.result = t.outcome
   where e.round_id = p_round_id
   group by e.user_id, e.team_id;
$$;

-- New: questions.
create or replace function public.team_match_to_json(p_match public.team_matches, p_team_id uuid, p_viewer uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.team_match_result(p_match, p_team_id) || jsonb_build_object(
    'closes_at', s.closes_at,
    'can_tip', now() < s.closes_at and public.can_tip_for_team(p_match.round_id, p_team_id, p_viewer),
    'win_xp', public.app_setting('team_win_xp'),
    'min_tippers', public.app_setting('team_min_tippers'),
    'players', (
      select jsonb_agg(
               jsonb_build_object(
                 'user_id', p.id,
                 'nickname', p.nickname,
                 'avatar_key', p.avatar_key,
                 'is_me', u.user_id = p_viewer,
                 'has_tipped', c.user_id is not null,
                 'points', c.points,
                 'hits', c.hits)
               order by c.points desc nulls last, p.nickname, u.user_id)
        from (select m.user_id from public.team_members m
               where m.team_id = p_team_id and m.left_at is null
              union
              select e.user_id from public.team_entries e
               where e.round_id = p_match.round_id and e.team_id = p_team_id) u
        -- The view leaves out blocked pairs.
        left join public.public_profiles p on p.id = u.user_id
        left join public.team_round_scores(p_match.round_id) c
          on c.user_id = u.user_id and c.team_id = p_team_id),
    'matches', (
      select jsonb_agg(
               jsonb_build_object(
                 'fixture_id', f.id,
                 'league_name', l.name,
                 'home_team', f.home_team,
                 'away_team', f.away_team,
                 'kickoff_at', f.kickoff_at,
                 'home_goals', f.home_goals,
                 'away_goals', f.away_goals,
                 'odds_home', rf.home,
                 'odds_draw', rf.draw,
                 'odds_away', rf.away,
                 'result', rf.result,
                 'my_outcome', (
                   select x.outcome
                     from public.team_tips x
                     join public.team_entries e on e.round_id = x.round_id and e.user_id = x.user_id
                    where x.round_id = rf.round_id and x.fixture_id = rf.fixture_id
                      and x.user_id = p_viewer and e.team_id = p_team_id),
                 -- Only once nobody can change a tip any more and the match has
                 -- started. This is the only place that gives them away.
                 'tips', case
                   when now() >= s.closes_at and (now() >= f.kickoff_at or rf.result is not null)
                   then (
                     select coalesce(jsonb_agg(
                              jsonb_build_object(
                                'nickname', p.nickname,
                                'avatar_key', p.avatar_key,
                                'outcome', x.outcome)
                              order by p.nickname, x.user_id), '[]'::jsonb)
                       from public.team_tips x
                       join public.team_entries e on e.round_id = x.round_id and e.user_id = x.user_id
                       left join public.public_profiles p on p.id = x.user_id
                      where x.round_id = rf.round_id and x.fixture_id = rf.fixture_id
                        and e.team_id = p_team_id and x.user_id <> p_viewer) end)
               order by f.kickoff_at, f.id)
        from public.team_round_fixtures rf
        join public.fixtures f on f.id = rf.fixture_id
        join public.leagues l on l.id = f.league_id
       where rf.round_id = p_match.round_id),
    'questions', (
      select coalesce(jsonb_agg(public.match_question_to_json(q, p_viewer) order by f.kickoff_at, q.id), '[]'::jsonb)
        from public.match_questions q
        join public.fixtures f on f.id = q.fixture_id
       where q.team_round_id = p_match.round_id)
  )
  from (select public.team_round_closes_at(p_match.round_id) as closes_at) s;
$$;

-- New: the questions have to be settled too.
create or replace function public.settle_team_rounds()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_finished integer := 0;
  v_failed integer := 0;
begin
  perform pg_advisory_xact_lock(hashtext('settle_team_rounds'));
  for v_id in
    select id from public.team_rounds
     where finished_at is null and now() >= public.team_round_closes_at(id)
     order by week
  loop
    begin
      perform 1 from public.team_rounds where id = v_id for update;
      -- Without a tip nobody waits for the results.
      if exists (select 1 from public.team_entries where round_id = v_id) then
        update public.team_round_fixtures rf
           set result = x.result
          from (
            select f.id, public.match_result(
                     f,
                     o.original_kickoff_at + make_interval(hours => r.postponed_wait_hours),
                     (select max(t.submitted_at) from public.team_tips t
                       where t.round_id = v_id and t.fixture_id = f.id)
                   ) as result
              from public.team_round_fixtures o
              join public.team_rounds r on r.id = o.round_id
              join public.fixtures f on f.id = o.fixture_id
             where o.round_id = v_id and o.result is null
          ) x
         where rf.round_id = v_id and rf.fixture_id = x.id and x.result is not null;
        continue when exists (
          select 1 from public.team_round_fixtures where round_id = v_id and result is null);
        perform public.settle_match_questions(p_team_round_id => v_id);
        continue when exists (
          select 1 from public.match_questions where team_round_id = v_id and status = 'open');
      end if;
      perform public.finish_team_round(v_id);
      v_finished := v_finished + 1;
    exception when others then
      v_failed := v_failed + 1;
      raise warning 'team round % was not closed: % (%)', v_id, sqlerrm, sqlstate;
    end;
  end loop;
  return jsonb_build_object('finished', v_finished, 'failed', v_failed);
end;
$$;

-- New: add_match_questions().
create or replace function public.open_team_round(p_now timestamptz default now())
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_monday timestamp := date_trunc('week', p_now at time zone 'Europe/Budapest');
  v_round_id uuid;
  v_fixtures bigint[];
begin
  if public.app_setting('teams_enabled') = 0
     or p_now < (v_monday + interval '1 day 10 hours') at time zone 'Europe/Budapest'
     or not exists (select 1 from public.teams where closed_at is null) then
    return null;
  end if;
  perform pg_advisory_xact_lock(hashtext('open_team_round'));
  if exists (select 1 from public.team_rounds where week = v_monday::date) then
    return null;
  end if;

  v_fixtures := public.week_fixtures(
    p_now, public.app_setting('team_round_matches'), public.app_setting('team_round_min_matches'));
  if v_fixtures is null then
    return null;
  end if;

  insert into public.team_rounds (week, postponed_wait_hours)
  values (v_monday::date, public.app_setting('postponed_wait_hours'))
  returning id into v_round_id;
  insert into public.team_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at)
  select v_round_id, f.id, o.home, o.draw, o.away, f.kickoff_at
    from public.fixtures f
    join public.odds o on o.fixture_id = f.id
   where f.id = any (v_fixtures);
  perform public.add_match_questions(p_team_round_id => v_round_id);
  perform public.pair_teams(v_round_id);
  perform public.add_team_event(m.user_id, 'round', m.team_id)
     from public.team_match_sides s
     join public.team_members m on m.team_id = s.team_id and m.left_at is null
    where s.round_id = v_round_id;
  return v_round_id;
end;
$$;

revoke all on function
  public.question_kinds(integer, timestamptz),
  public.add_match_questions(uuid, uuid),
  public.match_question_to_json(public.match_questions, uuid),
  public.answer_match_question(bigint, text),
  public.settle_match_questions(uuid, uuid)
  from public, anon, authenticated, service_role;
grant execute on function public.answer_match_question(bigint, text) to authenticated;
