-- Friend challenges: two sides tip on the same matches, without any stake.
-- Contract is verified by supabase/sql_checks/challenges_checks.sql.
-- See docs/core_logic/challenges.md.
--
-- Clients have no privilege on the tables. The other side's tips only leave the
-- server through challenge_to_json(), after the kickoff.

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('challenge_min_matches', 3, 1, 20, 'Kihívás: legkevesebb meccs'),
  ('challenge_max_matches', 5, 1, 20, 'Kihívás: legtöbb meccs'),
  ('challenges_per_day', 5, 0, 1000, 'Kihívás: ennyit indíthat egy felhasználó 24 óra alatt'),
  ('challenge_win_xp', 30, 0, 1000, 'Kihívás: a győztes XP-je');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------
create table public.challenges (
  id uuid primary key default gen_random_uuid(),
  created_by uuid not null references public.profiles (id) on delete cascade,
  request_id uuid not null,
  status text not null default 'invited'
    check (status in ('invited', 'accepted', 'finished', 'declined', 'expired')),
  -- Null while undecided, and after a draw.
  winner_side smallint check (winner_side in (1, 2)),
  -- Rule at the time of creation; later setting changes do not apply.
  postponed_wait_hours integer not null,
  created_at timestamptz not null default now(),
  closed_at timestamptz,
  constraint challenges_request_unique unique (created_by, request_id),
  constraint challenges_closed_at check ((closed_at is null) = (status in ('invited', 'accepted'))),
  constraint challenges_winner_finished check (winner_side is null or status = 'finished')
);

comment on column public.challenges.request_id is
  'Chosen by the app. Repeating a request returns the challenge it created.';

create index challenges_open_idx on public.challenges (status)
  where status in ('invited', 'accepted');

-- Side 1 is the challenger. Today one user on each side; a team challenge will
-- have more, so everything below counts by side.
create table public.challenge_participants (
  challenge_id uuid not null references public.challenges (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  side smallint not null check (side in (1, 2)),
  -- When the user challenged or accepted.
  joined_at timestamptz,
  primary key (challenge_id, user_id)
);

create index challenge_participants_user_idx on public.challenge_participants (user_id);

create table public.challenge_fixtures (
  challenge_id uuid not null references public.challenges (id) on delete cascade,
  fixture_id bigint not null references public.fixtures (id),
  -- Fixed at creation, so both sides get the same points for the same tip.
  home numeric(8, 2) not null check (home > 1),
  draw numeric(8, 2) not null check (draw > 1),
  away numeric(8, 2) not null check (away > 1),
  original_kickoff_at timestamptz not null,
  result text check (result in ('home', 'draw', 'away', 'void')),
  primary key (challenge_id, fixture_id)
);

comment on column public.challenge_fixtures.result is
  'Null until the match is decided. Never changes afterwards.';

create index challenge_fixtures_open_idx on public.challenge_fixtures (fixture_id)
  where result is null;

create table public.challenge_tips (
  challenge_id uuid not null,
  user_id uuid not null,
  fixture_id bigint not null,
  outcome text not null check (outcome in ('home', 'draw', 'away')),
  submitted_at timestamptz not null default now(),
  primary key (challenge_id, user_id, fixture_id),
  foreign key (challenge_id, user_id)
    references public.challenge_participants (challenge_id, user_id) on delete cascade,
  foreign key (challenge_id, fixture_id)
    references public.challenge_fixtures (challenge_id, fixture_id) on delete cascade
);

alter table public.challenges enable row level security;
alter table public.challenge_participants enable row level security;
alter table public.challenge_fixtures enable row level security;
alter table public.challenge_tips enable row level security;
revoke all on table public.challenges, public.challenge_participants,
  public.challenge_fixtures, public.challenge_tips
  from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Disappearing: a deleted account, a block
-- ---------------------------------------------------------------------------

-- Nothing is left of a challenge without one of its users.
create function public.delete_challenge_without_participant()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.challenges where id = old.challenge_id;
  return null;
end;
$$;

create trigger challenge_participants_deleted
  after delete on public.challenge_participants
  for each row execute function public.delete_challenge_without_participant();

create index user_events_challenge_idx on public.user_events ((payload ->> 'challenge_id'))
  where type = 'challenge';

create function public.delete_challenge_events()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.user_events
   where type = 'challenge' and payload ->> 'challenge_id' = old.id::text;
  return null;
end;
$$;

create trigger challenges_deleted
  after delete on public.challenges
  for each row execute function public.delete_challenge_events();

-- Finished challenges stay, but blocked pairs do not see them.
create function public.delete_open_challenges_of_blocked()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.challenges c
   where c.status in ('invited', 'accepted')
     and exists (select 1 from public.challenge_participants p
                  where p.challenge_id = c.id and p.user_id = new.blocker_id)
     and exists (select 1 from public.challenge_participants p
                  where p.challenge_id = c.id and p.user_id = new.blocked_id);
  return null;
end;
$$;

create trigger blocks_delete_open_challenges
  after insert on public.blocks
  for each row execute function public.delete_open_challenges_of_blocked();

-- ---------------------------------------------------------------------------
-- Results: the same rules as for tickets
-- ---------------------------------------------------------------------------

-- What a match decides: home, draw, away, void, or null while undecided.
-- p_submitted_at is when the last tip on it was sent.
create function public.match_result(
  p_fixture public.fixtures,
  p_deadline timestamptz,
  p_submitted_at timestamptz
)
returns text
language sql
stable
set search_path = ''
as $$
  select case
    -- Cancelled, technical loss, walkover: not decided on the pitch.
    when p_fixture.status in ('CANC', 'AWD', 'WO') then 'void'
    when p_fixture.status in ('FT', 'AET', 'PEN')
      and p_fixture.home_goals is not null
      and p_fixture.kickoff_at < p_deadline
      then case
        -- Sent after the real kickoff. Decided only now, at the end of the match:
        -- until then the source may still correct the kickoff, but a closed tip
        -- never opens again.
        when p_fixture.kickoff_at <= p_submitted_at then 'void'
        else case sign(p_fixture.home_goals - p_fixture.away_goals)
          when 1 then 'home' when 0 then 'draw' else 'away' end
      end
    -- Void only if the source still had no result after the deadline. An outage
    -- of the source must not void anything.
    when p_fixture.synced_at >= p_deadline then 'void'
  end;
$$;

-- What the match decides about a tip: won, lost, void, or null while undecided.
create or replace function public.tip_result(
  p_tip public.ticket_tips,
  p_fixture public.fixtures,
  p_wait_hours integer
)
returns text
language sql
stable
set search_path = ''
as $$
  select case
    when r.result is null or r.result = 'void' then r.result
    when r.result = p_tip.outcome then 'won'
    else 'lost'
  end
  from (
    select public.match_result(
      p_fixture,
      p_tip.original_kickoff_at + make_interval(hours => p_wait_hours),
      (select k.created_at from public.tickets k where k.id = p_tip.ticket_id)
    ) as result
  ) r;
$$;

-- Every match somebody is waiting for, with the end of the wait.
create view public.awaited_matches as
  select t.fixture_id, t.original_kickoff_at,
         t.original_kickoff_at + make_interval(hours => k.postponed_wait_hours) as deadline
    from public.ticket_tips t
    join public.tickets k on k.id = t.ticket_id
   where t.status = 'open'
  union all
  select cf.fixture_id, cf.original_kickoff_at,
         cf.original_kickoff_at + make_interval(hours => c.postponed_wait_hours)
    from public.challenge_fixtures cf
    join public.challenges c on c.id = cf.challenge_id
   where cf.result is null and c.status = 'accepted';

revoke all on table public.awaited_matches from public, anon, authenticated, service_role;

-- When a match is asked about: see 20261225160000_ticket_settlement.sql.
create or replace function public.fixtures_due_for_result()
returns setof bigint
language sql
stable
security definer
set search_path = ''
as $$
  select w.id
    from (
      select f.id,
             f.kickoff_at,
             greatest(f.synced_at, f.result_requested_at) as checked_at,
             least(f.kickoff_at, min(a.original_kickoff_at)) + interval '110 minutes' as due_from,
             min(a.deadline) as deadline
        from public.fixtures f
        join public.awaited_matches a on a.fixture_id = f.id
       group by f.id
    ) w
   where w.due_from <= now()
     and (
       w.checked_at <= now() - greatest(
         interval '10 minutes', least(interval '3 hours', (now() - w.due_from) / 6))
       or (w.deadline <= now() and w.checked_at < w.deadline)
     )
   order by w.kickoff_at, w.id;
$$;

create or replace function public.update_settlement_alerts()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_overdue bigint[];
  v_new integer;
  v_url text;
  v_text text;
begin
  select coalesce(array_agg(distinct f.id), '{}') into v_overdue
    from public.awaited_matches a
    join public.fixtures f on f.id = a.fixture_id
   where now() > least(
       case when f.status not in ('PST', 'SUSP', 'INT', 'ABD', 'TBD')
         then f.kickoff_at + interval '8 hours' end,
       a.deadline + interval '1 hour'
     );

  delete from public.settlement_alerts where fixture_id <> all (v_overdue);
  insert into public.settlement_alerts (fixture_id)
    select unnest(v_overdue)
    on conflict do nothing;
  get diagnostics v_new = row_count;

  if v_new > 0 then
    v_text := format(
      'Tipsterino: %s new match(es) without a result keep tickets or challenges open. See settlement_alerts.',
      v_new);
    raise warning '%', v_text;
    select decrypted_secret into v_url
      from vault.decrypted_secrets where name = 'settlement_alert_url';
    if v_url is not null then
      -- Slack reads "text", Discord reads "content".
      perform net.http_post(
        url := v_url,
        headers := '{"Content-Type": "application/json"}'::jsonb,
        body := jsonb_build_object('text', v_text, 'content', v_text));
    end if;
  end if;

  return v_new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Reading
-- ---------------------------------------------------------------------------

-- Tips can be given and changed until the first match closes. A kickoff moved
-- later does not open it again.
create function public.challenge_closes_at(p_challenge_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select min(least(cf.original_kickoff_at, f.kickoff_at))
           - make_interval(mins => public.app_setting('bet_close_minutes'))
    from public.challenge_fixtures cf
    join public.fixtures f on f.id = cf.fixture_id
   where cf.challenge_id = p_challenge_id;
$$;

-- A hit is worth its odds, everything else nothing.
create function public.challenge_points(p_challenge_id uuid, p_side smallint)
returns numeric
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(sum(case cf.result when 'home' then cf.home when 'draw' then cf.draw else cf.away end), 0)
    from public.challenge_participants p
    join public.challenge_tips t on t.challenge_id = p.challenge_id and t.user_id = p.user_id
    join public.challenge_fixtures cf
      on cf.challenge_id = t.challenge_id and cf.fixture_id = t.fixture_id and cf.result = t.outcome
   where p.challenge_id = p_challenge_id and p.side = p_side;
$$;

-- A challenge as one of its participants may see it. Null for anybody else, and
-- when one of the two blocked the other.
create function public.challenge_to_json(p_challenge public.challenges, p_viewer uuid)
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
       where cf.challenge_id = p_challenge.id)
  )
  from public.challenge_participants me
  join public.challenge_participants them
    on them.challenge_id = me.challenge_id and them.side <> me.side
  -- The view leaves out blocked pairs.
  join public.public_profiles o on o.id = them.user_id
  cross join lateral (select public.challenge_closes_at(p_challenge.id) as closes_at) s
  where me.challenge_id = p_challenge.id and me.user_id = p_viewer;
$$;

create function public.get_challenge(p_challenge_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.challenge_to_json(c, auth.uid())
    from public.challenges c where c.id = p_challenge_id;
$$;

-- The caller's challenges, newest first: the open ones, or a page of the closed
-- ones. The next page starts after the closing time and id of the last one.
create function public.list_challenges(
  p_closed boolean,
  p_limit integer default 20,
  p_after_at timestamptz default null,
  p_after_id uuid default null
)
returns setof jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select j.challenge
    from public.challenge_participants me
    join public.challenges c on c.id = me.challenge_id
    cross join lateral (select public.challenge_to_json(c, me.user_id) as challenge) j
   where me.user_id = auth.uid()
     and (c.closed_at is not null) = p_closed
     and j.challenge is not null
     and (p_after_at is null or (coalesce(c.closed_at, c.created_at), c.id) < (p_after_at, p_after_id))
   order by coalesce(c.closed_at, c.created_at) desc, c.id desc
   limit least(greatest(coalesce(p_limit, 20), 1), 100);
$$;

-- ---------------------------------------------------------------------------
-- Challenging and answering
-- ---------------------------------------------------------------------------

-- [{"fixture_id": 1, "outcome": "home"}, ...]. A call the app never makes raises.
create function public.check_challenge_tips(p_tips jsonb)
returns void
language plpgsql
stable
set search_path = ''
as $$
begin
  if jsonb_typeof(p_tips) is distinct from 'array' or exists (
    select 1
      from jsonb_array_elements(p_tips) as tip
     where jsonb_typeof(tip) <> 'object'
        or tip - array['fixture_id', 'outcome'] <> '{}'::jsonb
        or jsonb_typeof(tip -> 'fixture_id') is distinct from 'number'
        or tip ->> 'fixture_id' !~ '^-?[0-9]{1,18}$'
        or coalesce(tip ->> 'outcome', '') not in ('home', 'draw', 'away')
  ) then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
end;
$$;

create function public.add_challenge_event(p_user_id uuid, p_code text, p_challenge_id uuid, p_xp integer default null)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.user_events (user_id, type, code, amount, payload)
  values (p_user_id, 'challenge', p_code, p_xp, jsonb_build_object('challenge_id', p_challenge_id));
$$;

-- Challenges a friend with the caller's own tips.
--
-- Returns {"status": "created", "challenge": {...}} or
-- {"status": "rejected", "reason": ..., ...}. Reasons and their extra fields:
--   wrong_match_count     min, max
--   duplicate_fixture
--   not_friends
--   too_many_challenges   limit
--   matches_unavailable   fixture_ids: closed, or without fresh odds
create function public.create_challenge(p_request_id uuid, p_friend_id uuid, p_tips jsonb)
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
  perform public.add_challenge_event(p_friend_id, 'invited', v_challenge.id);

  return jsonb_build_object(
    'status', 'created', 'challenge', public.challenge_to_json(v_challenge, v_user_id));
end;
$$;

-- Tips of the caller, one for each match. The first ones of the invited user
-- accept the challenge, later ones replace the earlier ones of either user.
--
-- Returns {"status": "saved", "challenge": {...}} or {"status": "rejected",
-- "reason": ...} with not_found, not_open (declined or over) or closed (the first
-- match is about to start).
create function public.submit_challenge_tips(p_challenge_id uuid, p_tips jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_challenge public.challenges;
  v_side smallint;
  v_now timestamptz;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  perform public.check_challenge_tips(p_tips);

  select c.* into v_challenge
    from public.challenges c
   where c.id = p_challenge_id
     and exists (select 1 from public.challenge_participants p
                  where p.challenge_id = c.id and p.user_id = v_user_id)
     for update;
  if not found or public.challenge_to_json(v_challenge, v_user_id) is null then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  if v_challenge.status not in ('invited', 'accepted') then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_open');
  end if;
  v_now := clock_timestamp();
  if v_now >= public.challenge_closes_at(p_challenge_id) then
    return jsonb_build_object('status', 'rejected', 'reason', 'closed');
  end if;

  if jsonb_array_length(p_tips)
       <> (select count(*) from public.challenge_fixtures where challenge_id = p_challenge_id)
     or exists (
       select fixture_id from public.challenge_fixtures where challenge_id = p_challenge_id
       except
       select (tip ->> 'fixture_id')::bigint from jsonb_array_elements(p_tips) as tip
     ) then
    raise exception 'invalid_request' using errcode = '22023';
  end if;

  insert into public.challenge_tips as t (challenge_id, user_id, fixture_id, outcome, submitted_at)
  select p_challenge_id, v_user_id, s.fixture_id, s.outcome, v_now
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text)
  on conflict (challenge_id, user_id, fixture_id) do update
    set outcome = excluded.outcome, submitted_at = excluded.submitted_at
    where t.outcome <> excluded.outcome;

  select side into v_side from public.challenge_participants
   where challenge_id = p_challenge_id and user_id = v_user_id;
  if v_challenge.status = 'invited' and v_side = 2 then
    update public.challenge_participants set joined_at = now()
     where challenge_id = p_challenge_id and user_id = v_user_id;
    update public.challenges set status = 'accepted'
     where id = p_challenge_id returning * into v_challenge;
    perform public.add_challenge_event(v_challenge.created_by, 'accepted', p_challenge_id);
  end if;

  return jsonb_build_object(
    'status', 'saved', 'challenge', public.challenge_to_json(v_challenge, v_user_id));
end;
$$;

-- Only the invited user can decline. Returns whether the challenge was open.
create function public.decline_challenge(p_challenge_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_created_by uuid;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  update public.challenges c
     set status = 'declined', closed_at = now()
   where c.id = p_challenge_id
     and c.status = 'invited'
     and now() < public.challenge_closes_at(c.id)
     and exists (select 1 from public.challenge_participants p
                  where p.challenge_id = c.id and p.user_id = auth.uid() and p.side = 2)
  returning c.created_by into v_created_by;
  if v_created_by is null then
    return false;
  end if;
  perform public.add_challenge_event(v_created_by, 'declined', p_challenge_id);
  return true;
end;
$$;

-- ---------------------------------------------------------------------------
-- Closing
-- ---------------------------------------------------------------------------
alter table public.xp_ledger
  drop constraint xp_ledger_source_check,
  add constraint xp_ledger_source_check check (source in ('task', 'challenge'));

comment on column public.xp_ledger.reference_id is
  'What the XP was given for: the id of the task round or of the challenge.';

-- Ends the unanswered invitations and closes the challenges whose matches are
-- all decided. A failing challenge does not stop the others. Safe to repeat.
create function public.settle_challenges()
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

-- ---------------------------------------------------------------------------
-- A task for playing a challenge
-- ---------------------------------------------------------------------------
alter table public.tasks
  drop constraint tasks_metric_check,
  add constraint tasks_metric_check check (metric in
    ('ticket_leagues', 'matches', 'leagues', 'active_days', 'hits', 'challenges'));

comment on column public.tasks.metric is
  'ticket_leagues: leagues on one ticket. matches, leagues: different ones on submitted tickets. active_days: days with a ticket. hits: matches of the period with a won tip. challenges: started or accepted ones.';

insert into public.tasks (code, period, metric, target, xp, title_hu, title_en) values
  ('weekly_challenge', 'week', 'challenges', 1, 40,
   'Hívj ki egy barátot, vagy fogadj el egy kihívást', 'Challenge a friend or accept a challenge');

create or replace function public.task_progress(
  p_task public.tasks,
  p_starts_at timestamptz,
  p_ends_at timestamptz,
  p_user_id uuid default null
)
returns table (user_id uuid, progress bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if p_task.metric = 'hits' then
    return query
      select m.user_id, count(*)
        from (
          select k.user_id
            from public.ticket_tips t
            join public.tickets k on k.id = t.ticket_id
           where t.original_kickoff_at >= p_starts_at and t.original_kickoff_at < p_ends_at
             and (p_user_id is null or k.user_id = p_user_id)
           group by k.user_id, t.fixture_id
          having count(distinct t.outcome) = 1
             and bool_or(t.status = 'won'
                         and (p_task.outcome is null or t.outcome = p_task.outcome)
                         and (p_task.min_odds is null or t.odds >= p_task.min_odds))
        ) m
       group by m.user_id;
  elsif p_task.metric = 'challenges' then
    return query
      select c.user_id, count(*)
        from public.challenge_participants c
       where c.joined_at >= p_starts_at and c.joined_at < p_ends_at
         and (p_user_id is null or c.user_id = p_user_id)
       group by c.user_id;
  else
    return query
      with tips as (
        select k.user_id, k.id as ticket_id, k.created_at, f.id as fixture_id, f.league_id
          from public.tickets k
          join public.ticket_tips t on t.ticket_id = k.id
          join public.fixtures f on f.id = t.fixture_id
         where k.created_at >= p_starts_at and k.created_at < p_ends_at
           and (p_user_id is null or k.user_id = p_user_id)
           and (p_task.outcome is null or t.outcome = p_task.outcome)
           and (p_task.min_odds is null or t.odds >= p_task.min_odds)
      ), counted as (
        select s.user_id,
               count(distinct case p_task.metric
                 when 'active_days'
                   then (s.created_at at time zone 'Europe/Budapest')::date::text
                 when 'matches' then s.fixture_id::text
                 else s.league_id::text
               end) as n
          from tips s
         -- The best ticket counts, not all of them together.
         group by s.user_id, case when p_task.metric = 'ticket_leagues' then s.ticket_id end
      )
      select c.user_id, max(c.n) from counted c group by c.user_id;
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Privileges and schedule
-- ---------------------------------------------------------------------------
revoke all on function
  public.delete_challenge_without_participant(),
  public.delete_challenge_events(),
  public.delete_open_challenges_of_blocked(),
  public.match_result(public.fixtures, timestamptz, timestamptz),
  public.challenge_closes_at(uuid),
  public.challenge_points(uuid, smallint),
  public.challenge_to_json(public.challenges, uuid),
  public.get_challenge(uuid),
  public.list_challenges(boolean, integer, timestamptz, uuid),
  public.check_challenge_tips(jsonb),
  public.add_challenge_event(uuid, text, uuid, integer),
  public.create_challenge(uuid, uuid, jsonb),
  public.submit_challenge_tips(uuid, jsonb),
  public.decline_challenge(uuid),
  public.settle_challenges()
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_challenge(uuid),
  public.list_challenges(boolean, integer, timestamptz, uuid),
  public.create_challenge(uuid, uuid, jsonb),
  public.submit_challenge_tips(uuid, jsonb),
  public.decline_challenge(uuid)
  to authenticated;

-- Together with the tickets, after each download of results.
select cron.schedule('settle-challenges', '2-59/5 * * * *', 'select public.settle_challenges()');
