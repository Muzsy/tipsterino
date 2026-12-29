-- Cups of friends: one player organises, the others join for free, and everybody
-- tips on the same matches every week or every day. No stake, no XP, no TippCoin.
-- Hidden until cups_enabled. Clients have no privilege on the tables.
-- Contract is verified by supabase/sql_checks/cups_checks.sql.
-- See docs/core_logic/cups.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('cups_enabled', 0, 0, 2, 'Baráti kupa (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);
insert into public.app_settings (key, value, min_value, max_value, description) values
  ('cup_min_players', 4, 2, 16, 'Kupa: ennyi játékostól indul el'),
  ('cup_max_players', 16, 2, 50, 'Kupa: legfeljebb ennyi játékos'),
  ('cup_week_matches', 5, 1, 10, 'Kupa: meccsek száma egy heti fordulóban'),
  ('cup_day_matches', 3, 1, 10, 'Kupa: meccsek száma egy napi fordulóban'),
  ('cups_per_organiser', 2, 0, 50, 'Kupa: ennyi be nem fejezett kupája lehet egy szervezőnek'),
  ('cup_waiting_days', 14, 1, 90, 'Kupa: ennyi nap után elmarad, ha nincs elég játékos');

create table public.cups (
  id uuid primary key default gen_random_uuid(),
  -- The editions of a cup have the same series: the id of the first one.
  series_id uuid not null,
  edition integer not null default 1 check (edition > 0),
  name text not null,
  trophy smallint not null check (trophy between 1 and 4),
  -- Null once the organiser left.
  organiser_id uuid references public.profiles (id) on delete set null,
  request_id uuid,
  -- Of the link, like those in public.invites. Ends with the cup.
  code text unique,
  rhythm text not null check (rhythm in ('week', 'day')),
  length integer not null,
  postponed_wait_hours integer not null,
  created_at timestamptz not null default now(),
  finished_at timestamptz,
  constraint cups_length check (length in (2, 4, 6) and rhythm = 'week' or length in (5, 7, 14) and rhythm = 'day'),
  constraint cups_edition unique (series_id, edition),
  constraint cups_request unique (organiser_id, request_id)
);

create table public.cup_members (
  cup_id uuid not null references public.cups (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  invited_at timestamptz not null default now(),
  joined_at timestamptz,
  -- Kept, so that a refusal is not followed by the next invitation.
  declined_at timestamptz,
  -- Set at the end, so a deleted account does not change an old result.
  place integer,
  is_winner boolean not null default false,
  primary key (cup_id, user_id),
  check (joined_at is null or declined_at is null)
);
create index cup_members_user_idx on public.cup_members (user_id);

create table public.cup_rounds (
  id uuid primary key default gen_random_uuid(),
  cup_id uuid not null references public.cups (id) on delete cascade,
  number integer not null,
  -- The Monday of the week or the day itself, by the Hungarian calendar.
  starts_on date not null,
  created_at timestamptz not null default now(),
  finished_at timestamptz,
  constraint cup_rounds_number unique (cup_id, number),
  constraint cup_rounds_date unique (cup_id, starts_on)
);
create index cup_rounds_unfinished_idx on public.cup_rounds (id) where finished_at is null;

create table public.cup_round_fixtures (
  round_id uuid not null references public.cup_rounds (id) on delete cascade,
  fixture_id bigint not null references public.fixtures (id),
  home numeric(8, 2) not null,
  draw numeric(8, 2) not null,
  away numeric(8, 2) not null,
  original_kickoff_at timestamptz not null,
  result text check (result in ('home', 'draw', 'away', 'void')),
  primary key (round_id, fixture_id)
);
create index cup_round_fixtures_fixture_idx on public.cup_round_fixtures (fixture_id);

create table public.cup_entries (
  round_id uuid not null references public.cup_rounds (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  submitted_at timestamptz not null default now(),
  primary key (round_id, user_id)
);
create index cup_entries_user_idx on public.cup_entries (user_id);

create table public.cup_tips (
  round_id uuid not null,
  user_id uuid not null,
  fixture_id bigint not null,
  outcome text not null check (outcome in ('home', 'draw', 'away')),
  submitted_at timestamptz not null default now(),
  primary key (round_id, user_id, fixture_id),
  foreign key (round_id, user_id) references public.cup_entries (round_id, user_id) on delete cascade,
  foreign key (round_id, fixture_id) references public.cup_round_fixtures (round_id, fixture_id) on delete cascade
);
create index cup_tips_user_idx on public.cup_tips (user_id);

alter table public.cups enable row level security;
alter table public.cup_members enable row level security;
alter table public.cup_rounds enable row level security;
alter table public.cup_round_fixtures enable row level security;
alter table public.cup_entries enable row level security;
alter table public.cup_tips enable row level security;
revoke all on table public.cups, public.cup_members, public.cup_rounds, public.cup_round_fixtures,
  public.cup_entries, public.cup_tips
  from public, anon, authenticated, service_role;

-- The results of these matches are asked for too.
create or replace view public.awaited_matches as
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
   where cf.result is null and c.status = 'accepted'
  union all
  select rf.fixture_id, rf.original_kickoff_at,
         rf.original_kickoff_at + make_interval(hours => r.postponed_wait_hours)
    from public.team_round_fixtures rf
    join public.team_rounds r on r.id = rf.round_id
   where rf.result is null and r.finished_at is null
     and exists (select 1 from public.team_entries e where e.round_id = r.id)
  union all
  select mf.fixture_id, mf.original_kickoff_at,
         mf.original_kickoff_at + make_interval(hours => r.postponed_wait_hours)
    from public.machine_round_fixtures mf
    join public.machine_rounds r on r.id = mf.round_id
   where mf.result is null and r.finished_at is null
     and exists (select 1 from public.machine_entries e where e.round_id = r.id)
  union all
  select cf.fixture_id, cf.original_kickoff_at,
         cf.original_kickoff_at + make_interval(hours => c.postponed_wait_hours)
    from public.cup_round_fixtures cf
    join public.cup_rounds r on r.id = cf.round_id
    join public.cups c on c.id = r.cup_id
   where cf.result is null and r.finished_at is null
     and exists (select 1 from public.cup_entries e where e.round_id = r.id);

-- ---------------------------------------------------------------------------
-- Points
-- ---------------------------------------------------------------------------

-- Tips can be given and changed until the first match closes. A kickoff moved
-- later does not open it again.
create function public.cup_round_closes_at(p_round_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select min(least(cf.original_kickoff_at, f.kickoff_at))
           - make_interval(mins => public.app_setting('bet_close_minutes'))
    from public.cup_round_fixtures cf
    join public.fixtures f on f.id = cf.fixture_id
   where cf.round_id = p_round_id;
$$;

create function public.cup_size(p_cup_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select count(*)::integer from public.cup_members where cup_id = p_cup_id and joined_at is not null;
$$;

-- Every player in every round that has closed. A hit is worth its odds, a missed
-- round nothing. The weakest round that is over does not count, in a daily cup one
-- in every seven days, once there are two of them.
create function public.cup_round_scores(p_cup_id uuid)
returns table (user_id uuid, round_id uuid, points numeric, hits bigint, is_dropped boolean)
language sql
stable
security definer
set search_path = ''
as $$
  select s.user_id, s.round_id, s.points, s.hits,
         s.is_over and s.finished > 1
           and row_number() over (
                 partition by s.user_id, s.part, s.is_over order by s.points, s.hits, s.number) = 1
    from (
      select x.*, count(*) filter (where x.is_over) over (partition by x.user_id, x.part) as finished
        from (
          select m.user_id, r.id as round_id, r.number, r.finished_at is not null as is_over,
                 case c.rhythm when 'day' then (r.number - 1) / 7 else 0 end as part,
                 coalesce(sum(case cf.result when 'home' then cf.home when 'draw' then cf.draw else cf.away end), 0) as points,
                 count(cf.fixture_id) as hits
            from public.cups c
            join public.cup_members m on m.cup_id = c.id and m.joined_at is not null
            join public.cup_rounds r on r.cup_id = c.id and now() >= public.cup_round_closes_at(r.id)
            left join public.cup_tips t on t.round_id = r.id and t.user_id = m.user_id
            left join public.cup_round_fixtures cf
              on cf.round_id = t.round_id and cf.fixture_id = t.fixture_id and cf.result = t.outcome
           where c.id = p_cup_id
           group by m.user_id, r.id, c.rhythm
        ) x
    ) s;
$$;

-- More points, then more hits. Whoever is equal in both shares the place.
create function public.cup_table(p_cup_id uuid)
returns table (user_id uuid, points numeric, hits bigint, place bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select s.user_id, s.points, s.hits, rank() over (order by s.points desc, s.hits desc)
    from (
      select m.user_id,
             coalesce(sum(r.points) filter (where not r.is_dropped), 0) as points,
             coalesce(sum(r.hits) filter (where not r.is_dropped), 0)::bigint as hits
        from public.cup_members m
        left join public.cup_round_scores(p_cup_id) r on r.user_id = m.user_id
       where m.cup_id = p_cup_id and m.joined_at is not null
       group by m.user_id
    ) s;
$$;

create function public.add_cup_event(p_user_id uuid, p_code text, p_cup public.cups, p_place integer default null)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.user_events (user_id, type, code, amount, payload)
  values (p_user_id, 'cup', p_code, p_place, jsonb_build_object('cup_id', p_cup.id, 'cup_name', p_cup.name));
$$;

-- ---------------------------------------------------------------------------
-- Reading
-- ---------------------------------------------------------------------------
create function public.cup_caller()
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('cups_enabled') <> 1 then
    raise exception 'cups_disabled' using errcode = '55000';
  end if;
  return auth.uid();
end;
$$;

-- Players can come until the tips of the first round close.
create function public.is_cup_joinable(p_cup_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select not exists (
    select 1 from public.cup_rounds r
     where r.cup_id = p_cup_id and (r.number > 1 or clock_timestamp() >= public.cup_round_closes_at(r.id)));
$$;

-- Nobody meets a player in a cup whom they blocked, or who blocked them.
create function public.is_cup_free_of_blocks(p_cup_id uuid, p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select not exists (
    select 1
      from public.cup_members m
      join public.blocks b
        on (b.blocker_id = m.user_id and b.blocked_id = p_user_id)
        or (b.blocker_id = p_user_id and b.blocked_id = m.user_id)
     where m.cup_id = p_cup_id and m.joined_at is not null);
$$;

-- A cup from the view of one who plays in it or is invited. The caller checks that.
create function public.cup_to_json(p_cup_id uuid, p_viewer uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', c.id,
    'name', c.name,
    'trophy', c.trophy,
    'edition', c.edition,
    'rhythm', c.rhythm,
    'length', c.length,
    'created_at', c.created_at,
    'closed_at', c.finished_at,
    'is_organiser', c.organiser_id is not distinct from p_viewer,
    'organiser', (
      select jsonb_build_object('user_id', p.id, 'nickname', p.nickname, 'avatar_key', p.avatar_key)
        from public.public_profiles p where p.id = c.organiser_id),
    'has_joined', me.joined_at is not null,
    'is_joinable', c.finished_at is null and public.is_cup_joinable(c.id),
    'min_players', public.app_setting('cup_min_players'),
    'max_players', public.app_setting('cup_max_players'),
    'matches_per_round', public.app_setting(case c.rhythm when 'day' then 'cup_day_matches' else 'cup_week_matches' end),
    'code', case when c.organiser_id = p_viewer then c.code end,
    -- Whether there is a later edition already.
    'has_next', exists (select 1 from public.cups n where n.series_id = c.series_id and n.edition > c.edition),
    'players', (
      select coalesce(jsonb_agg(
               jsonb_build_object(
                 'user_id', p.id,
                 'nickname', p.nickname,
                 'avatar_key', p.avatar_key,
                 'is_me', m.user_id = p_viewer,
                 'points', t.points,
                 'hits', t.hits,
                 'place', coalesce(m.place, t.place),
                 'is_winner', m.is_winner)
               order by coalesce(m.place, t.place), p.nickname, m.user_id), '[]'::jsonb)
        from public.cup_members m
        join public.cup_table(c.id) t on t.user_id = m.user_id
        -- The view leaves out blocked pairs.
        left join public.public_profiles p on p.id = m.user_id
       where m.cup_id = c.id),
    -- Only for the organiser, and a refusal looks like no answer.
    'invited', (
      select coalesce(jsonb_agg(
               jsonb_build_object('user_id', p.id, 'nickname', p.nickname, 'avatar_key', p.avatar_key)
               order by p.nickname), '[]'::jsonb)
        from public.cup_members m
        join public.public_profiles p on p.id = m.user_id
       where m.cup_id = c.id and m.joined_at is null and c.organiser_id = p_viewer),
    'rounds', (
      select coalesce(jsonb_agg(
               jsonb_build_object(
                 'id', r.id,
                 'number', r.number,
                 'starts_on', r.starts_on,
                 'closes_at', x.closes_at,
                 'closed_at', r.finished_at,
                 'has_tipped', exists (
                   select 1 from public.cup_entries e where e.round_id = r.id and e.user_id = p_viewer),
                 'tippers', (select count(*) from public.cup_entries e where e.round_id = r.id),
                 'points', s.points,
                 'is_dropped', coalesce(s.is_dropped, false))
               order by r.number), '[]'::jsonb)
        from public.cup_rounds r
        cross join lateral (select public.cup_round_closes_at(r.id) as closes_at) x
        left join public.cup_round_scores(c.id) s on s.round_id = r.id and s.user_id = p_viewer
       where r.cup_id = c.id),
    -- The names on the trophy: every finished edition with its winners.
    'history', (
      select coalesce(jsonb_agg(
               jsonb_build_object(
                 'edition', h.edition,
                 'closed_at', h.finished_at,
                 'winners', (
                   select coalesce(jsonb_agg(p.nickname order by p.nickname), '[]'::jsonb)
                     from public.cup_members m
                     join public.public_profiles p on p.id = m.user_id
                    where m.cup_id = h.id and m.is_winner))
               order by h.edition desc), '[]'::jsonb)
        from public.cups h
       where h.series_id = c.series_id and h.finished_at is not null and h.edition <= c.edition))
    from public.cups c
    left join public.cup_members me on me.cup_id = c.id and me.user_id = p_viewer
   where c.id = p_cup_id;
$$;

-- The caller's cups: open invitations, unfinished ones and the last ten that are
-- over, the newest first.
create function public.list_cups()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.cup_caller();
begin
  return coalesce((
    select jsonb_agg(public.cup_to_json(x.id, v_user_id) order by x.finished_at desc nulls first, x.created_at desc)
      from (
        select c.id, c.created_at, c.finished_at,
               row_number() over (partition by c.finished_at is null order by c.finished_at desc) as n
          from public.cup_members m
          join public.cups c on c.id = m.cup_id
         where m.user_id = v_user_id
           and (m.joined_at is not null
                or m.declined_at is null and c.finished_at is null
                   and public.is_cup_joinable(c.id) and public.is_cup_free_of_blocks(c.id, v_user_id))
      ) x
     where x.finished_at is null or x.n <= 10), '[]'::jsonb);
end;
$$;

-- The matches of a round with the caller's tips, and after the kickoff with those
-- of the others. Null for somebody who does not play in the cup.
create function public.get_cup_round(p_round_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.cup_caller();
begin
  return (
    select jsonb_build_object(
      'round_id', r.id,
      'cup_id', r.cup_id,
      'number', r.number,
      'starts_on', r.starts_on,
      'closes_at', s.closes_at,
      'closed_at', r.finished_at,
      'tippers', (select count(*) from public.cup_entries e where e.round_id = r.id),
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
                   'my_outcome', (
                     select t.outcome from public.cup_tips t
                      where t.round_id = r.id and t.fixture_id = f.id and t.user_id = v_user_id),
                   -- Only once nobody can change a tip any more and the match has
                   -- started. This is the only place that gives them away.
                   'tips', case
                     when now() >= s.closes_at and (now() >= f.kickoff_at or cf.result is not null)
                     then (
                       select coalesce(jsonb_agg(
                                jsonb_build_object('nickname', p.nickname, 'outcome', t.outcome)
                                order by p.nickname, t.user_id), '[]'::jsonb)
                         from public.cup_tips t
                         join public.cup_members o on o.cup_id = r.cup_id and o.user_id = t.user_id
                         left join public.public_profiles p on p.id = t.user_id
                        where t.round_id = r.id and t.fixture_id = f.id and t.user_id <> v_user_id) end)
                 order by f.kickoff_at, f.id)
          from public.cup_round_fixtures cf
          join public.fixtures f on f.id = cf.fixture_id
          join public.leagues l on l.id = f.league_id
         where cf.round_id = r.id))
      from public.cup_rounds r
      join public.cup_members m on m.cup_id = r.cup_id and m.user_id = v_user_id and m.joined_at is not null
      cross join lateral (select public.cup_round_closes_at(r.id) as closes_at) s
     where r.id = p_round_id);
end;
$$;

-- The trophies on a profile, the newest first. The names of the cups stay among
-- their players.
create function public.get_cup_wins(p_user_id uuid default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_id uuid := coalesce(p_user_id, public.cup_caller());
begin
  perform public.cup_caller();
  -- The same profiles are hidden as for the badges.
  if public.get_profile(v_id) ->> 'level' is null then
    return '[]'::jsonb;
  end if;
  return (
    select coalesce(jsonb_agg(jsonb_build_object('trophy', c.trophy, 'won_at', c.finished_at)
                              order by c.finished_at desc), '[]'::jsonb)
      from public.cup_members m
      join public.cups c on c.id = m.cup_id
     where m.user_id = v_id and m.is_winner);
end;
$$;

-- ---------------------------------------------------------------------------
-- Organising
-- ---------------------------------------------------------------------------

-- The organiser plays too, and gets the link of the cup.
create function public.add_cup(
  p_organiser_id uuid, p_series_id uuid, p_edition integer, p_request_id uuid,
  p_name text, p_trophy integer, p_rhythm text, p_length integer)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid := gen_random_uuid();
begin
  insert into public.cups (id, series_id, edition, name, trophy, organiser_id, request_id, code, rhythm, length, postponed_wait_hours)
  values (v_id, coalesce(p_series_id, v_id), p_edition, p_name, p_trophy, p_organiser_id, p_request_id,
          public.new_invite_code(), p_rhythm, p_length, public.app_setting('postponed_wait_hours'));
  insert into public.cup_members (cup_id, user_id, joined_at) values (v_id, p_organiser_id, now());
  return v_id;
end;
$$;

-- Null when the user may organise one more, otherwise the reason.
create function public.cup_refusal(p_user_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case when count(*) >= public.app_setting('cups_per_organiser') then 'too_many_cups' end
    from public.cups where organiser_id = p_user_id and finished_at is null;
$$;

-- Returns {"status": "created", "cup": {...}} or {"status": "rejected", "reason":
-- ...} with invalid_name, too_many_cups or rate_limited. Safe to repeat with the
-- same request.
create function public.create_cup(
  p_request_id uuid, p_name text, p_trophy integer, p_rhythm text, p_length integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.cup_caller();
  v_id uuid;
  v_reason text;
begin
  if p_request_id is null or (p_trophy between 1 and 4
       and (p_rhythm = 'week' and p_length in (2, 4, 6) or p_rhythm = 'day' and p_length in (5, 7, 14))) is not true then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  perform pg_advisory_xact_lock(hashtext('create_cup'), hashtext(v_user_id::text));
  select id into v_id from public.cups where organiser_id = v_user_id and request_id = p_request_id;
  if v_id is null then
    v_reason := case when not public.is_valid_team_name(p_name) then 'invalid_name'
                     else public.cup_refusal(v_user_id) end;
    if v_reason is null and not public.consume_bonus_rpc_token(v_user_id, 'create_cup', 86400, 10) then
      v_reason := 'rate_limited';
    end if;
    if v_reason is not null then
      return jsonb_build_object('status', 'rejected', 'reason', v_reason);
    end if;
    v_id := public.add_cup(v_user_id, null, 1, p_request_id, btrim(p_name), p_trophy, p_rhythm, p_length);
  end if;
  return jsonb_build_object('status', 'created', 'cup', public.cup_to_json(v_id, v_user_id));
end;
$$;

-- The next edition of a finished cup, with everybody of it invited. Answers like
-- create_cup(), also with not_found. Safe to repeat.
create function public.repeat_cup(p_cup_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.cup_caller();
  v_cup public.cups;
  v_id uuid;
  v_reason text;
begin
  perform pg_advisory_xact_lock(hashtext('create_cup'), hashtext(v_user_id::text));
  select * into v_cup
    from public.cups where id = p_cup_id and organiser_id = v_user_id and finished_at is not null;
  if not found then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  select id into v_id from public.cups where series_id = v_cup.series_id and edition = v_cup.edition + 1;
  if v_id is null then
    v_reason := public.cup_refusal(v_user_id);
    if v_reason is not null then
      return jsonb_build_object('status', 'rejected', 'reason', v_reason);
    end if;
    v_id := public.add_cup(v_user_id, v_cup.series_id, v_cup.edition + 1, null,
                           v_cup.name, v_cup.trophy, v_cup.rhythm, v_cup.length);
    perform public.invite_to_cup(v_id, m.user_id)
       from public.cup_members m
      where m.cup_id = p_cup_id and m.joined_at is not null and m.user_id <> v_user_id;
  end if;
  return jsonb_build_object('status', 'created', 'cup', public.cup_to_json(v_id, v_user_id));
end;
$$;

-- By the organiser: a friend, or somebody who played in the cup before. Returns
-- invited (also after a refusal), unavailable or closed.
create function public.invite_to_cup(p_cup_id uuid, p_user_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_me uuid := public.cup_caller();
  v_cup public.cups;
begin
  select * into v_cup
    from public.cups where id = p_cup_id and organiser_id = v_me and finished_at is null for update;
  if not found or not public.is_cup_joinable(p_cup_id) then
    return 'closed';
  end if;
  if exists (select 1 from public.cup_members where cup_id = p_cup_id and user_id = p_user_id) then
    return 'invited';
  end if;
  if not public.setting_on_for('cups_enabled', p_user_id)
     or not public.is_cup_free_of_blocks(p_cup_id, p_user_id)
     or not (public.is_friend_of(v_me, p_user_id) or exists (
       select 1 from public.cup_members m
         join public.cups c on c.id = m.cup_id
        where c.series_id = v_cup.series_id and m.user_id = p_user_id and m.joined_at is not null)) then
    return 'unavailable';
  end if;
  insert into public.cup_members (cup_id, user_id) values (p_cup_id, p_user_id);
  perform public.add_cup_event(p_user_id, 'invited', v_cup);
  return 'invited';
end;
$$;

-- ---------------------------------------------------------------------------
-- Joining and leaving
-- ---------------------------------------------------------------------------

-- Returns joined, member, full or closed.
create function public.add_cup_player(p_cup_id uuid, p_user_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- One at a time per cup, so it never gets too many players.
  perform 1 from public.cups where id = p_cup_id for update;
  if exists (select 1 from public.cup_members
              where cup_id = p_cup_id and user_id = p_user_id and joined_at is not null) then
    return 'member';
  elsif not public.is_cup_joinable(p_cup_id) then
    return 'closed';
  elsif public.cup_size(p_cup_id) >= public.app_setting('cup_max_players') then
    return 'full';
  end if;
  insert into public.cup_members as m (cup_id, user_id, joined_at) values (p_cup_id, p_user_id, now())
  on conflict (cup_id, user_id) do update set joined_at = now(), declined_at = null;
  return 'joined';
end;
$$;

-- Returns the values of add_cup_player(), declined, or invalid.
create function public.answer_cup_invitation(p_cup_id uuid, p_accept boolean)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.cup_caller();
begin
  if p_accept is null then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  if not exists (select 1 from public.cup_members where cup_id = p_cup_id and user_id = v_user_id)
     or not public.is_cup_free_of_blocks(p_cup_id, v_user_id) then
    return 'invalid';
  end if;
  if p_accept then
    return public.add_cup_player(p_cup_id, v_user_id);
  end if;
  update public.cup_members set declined_at = now()
   where cup_id = p_cup_id and user_id = v_user_id and joined_at is null;
  return 'declined';
end;
$$;

-- The cup behind a link, for a user or a guest (null). Null when there is none to join.
create function public.find_cup_by_code(p_code text, p_user_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select c.id
    from public.cups c
   where c.code = lower(btrim(p_code)) and c.finished_at is null
     -- A guest sees the page too: whoever registers may join only while it is on for them.
     and case when p_user_id is null then (select s.value = 1 from public.app_settings s where s.key = 'cups_enabled')
              else public.setting_on_for('cups_enabled', p_user_id) end
     and public.is_cup_free_of_blocks(c.id, p_user_id);
$$;

create function public.join_cup_by_code(p_code text, p_user_id uuid)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cup_id uuid := public.find_cup_by_code(p_code, p_user_id);
begin
  return case when v_cup_id is null then 'invalid' else public.add_cup_player(v_cup_id, p_user_id) end;
end;
$$;

-- Returns {"status": ..., "cup_id": ...} with the values of add_cup_player(),
-- invalid or rate_limited.
create function public.join_cup(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.cup_caller();
begin
  -- The same limit as for the other invites: they guess the same codes.
  if not public.consume_bonus_rpc_token(v_user_id, 'redeem_invite', 3600, 20) then
    return jsonb_build_object('status', 'rate_limited');
  end if;
  return jsonb_build_object(
    'status', public.join_cup_by_code(p_code, v_user_id),
    'cup_id', public.find_cup_by_code(p_code, v_user_id));
end;
$$;

-- Leaving takes the own tips and points along. The organiser takes the whole cup
-- while others can still join, later it goes on without them. Returns whether the
-- caller was in it. A finished cup stays as it is.
create function public.leave_cup(p_cup_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.cup_caller();
  v_cup public.cups;
begin
  select c.* into v_cup
    from public.cups c
    join public.cup_members m on m.cup_id = c.id and m.user_id = v_user_id and m.joined_at is not null
   where c.id = p_cup_id and c.finished_at is null
     for update of c;
  if not found then
    return false;
  end if;
  if v_cup.organiser_id = v_user_id and public.is_cup_joinable(p_cup_id) then
    perform public.add_cup_event(user_id, 'called_off', v_cup)
       from public.cup_members where cup_id = p_cup_id and joined_at is not null and user_id <> v_user_id;
    delete from public.cups where id = p_cup_id;
    return true;
  end if;
  delete from public.cup_entries e using public.cup_rounds r
   where r.id = e.round_id and r.cup_id = p_cup_id and e.user_id = v_user_id;
  delete from public.cup_members where cup_id = p_cup_id and user_id = v_user_id;
  if v_cup.organiser_id = v_user_id then
    update public.cups set organiser_id = null, code = null where id = p_cup_id;
  end if;
  return true;
end;
$$;

-- ---------------------------------------------------------------------------
-- Tipping
-- ---------------------------------------------------------------------------

-- Saves or changes the caller's tips on every match of the round. Returns saved,
-- closed or not_found.
create function public.submit_cup_tips(p_round_id uuid, p_tips jsonb)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.cup_caller();
  v_now timestamptz;
begin
  perform public.check_challenge_tips(p_tips);
  -- Waits for a running settlement or for leaving, so no tip comes after it.
  perform 1
    from public.cup_rounds r
    join public.cup_members m on m.cup_id = r.cup_id and m.user_id = v_user_id and m.joined_at is not null
   where r.id = p_round_id
     for share;
  if not found then
    return 'not_found';
  end if;
  v_now := clock_timestamp();
  if v_now >= public.cup_round_closes_at(p_round_id) then
    return 'closed';
  end if;
  -- Exactly one tip on each match.
  if (select array_agg((tip ->> 'fixture_id')::bigint order by (tip ->> 'fixture_id')::bigint)
        from jsonb_array_elements(p_tips) as tip)
     is distinct from
     (select array_agg(fixture_id order by fixture_id)
        from public.cup_round_fixtures where round_id = p_round_id) then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  insert into public.cup_entries (round_id, user_id, submitted_at) values (p_round_id, v_user_id, v_now)
  on conflict (round_id, user_id) do nothing;
  insert into public.cup_tips as t (round_id, user_id, fixture_id, outcome, submitted_at)
  select p_round_id, v_user_id, s.fixture_id, s.outcome, v_now
    from jsonb_to_recordset(p_tips) as s(fixture_id bigint, outcome text)
  on conflict (round_id, user_id, fixture_id) do update
    set outcome = excluded.outcome, submitted_at = excluded.submitted_at
    where t.outcome <> excluded.outcome;
  return 'saved';
end;
$$;

-- ---------------------------------------------------------------------------
-- Opening the rounds
-- ---------------------------------------------------------------------------

-- The matches of one day, from 10:00 by the Hungarian clock, so that nobody has to
-- tip at night. Chosen like those of the week. Null when there are not enough.
create function public.day_fixtures(p_day date, p_now timestamptz, p_count integer)
returns bigint[]
language sql
stable
security definer
set search_path = ''
as $$
  select case when count(*) = p_count then array_agg(c.id) end
    from (
      select f.id
        from public.fixtures f
        join public.leagues l on l.id = f.league_id and l.is_enabled
        join public.odds o on o.fixture_id = f.id
       where f.status = 'NS'
         and f.kickoff_at >= greatest((p_day + time '10:00') at time zone 'Europe/Budapest', p_now + interval '3 hours')
         and f.kickoff_at < (p_day + 1)::timestamp at time zone 'Europe/Budapest'
         and p_now < o.synced_at + make_interval(hours => public.app_setting('odds_stale_hours'))
       order by l.is_reserve, row_number() over (partition by l.id order by least(o.home, o.draw, o.away) desc, f.id),
                l.sort_order, f.id
       limit p_count
    ) c;
$$;

-- Opens the next round of a cup when it is time and there are enough matches. A
-- week or a day without them is left out, and the cup lasts longer. Returns whether
-- it did.
create function public.open_cup_round(p_cup public.cups, p_now timestamptz)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_local timestamp := p_now at time zone 'Europe/Budapest';
  v_monday timestamp := date_trunc('week', v_local);
  v_last public.cup_rounds;
  v_day date;
  v_fixtures bigint[];
  v_round_id uuid;
begin
  select * into v_last from public.cup_rounds where cup_id = p_cup.id order by number desc limit 1;
  if v_last.number >= p_cup.length then
    return false;
  end if;
  if v_last.id is null and public.cup_size(p_cup.id) < public.app_setting('cup_min_players') then
    return false;
  end if;

  if p_cup.rhythm = 'week' then
    v_day := v_monday::date;
    -- From Tuesday 10:00, and the first round not after Thursday: the others have to
    -- have time to join.
    if v_last.starts_on >= v_day
       or v_local < v_monday + interval '1 day 10 hours'
       or v_last.id is null and v_local >= v_monday + interval '4 days' then
      return false;
    end if;
    v_fixtures := public.week_fixtures(
      p_now, public.app_setting('cup_week_matches'), least(3, public.app_setting('cup_week_matches')));
  else
    -- The matches of a day from 10:00 of the day before.
    foreach v_day in array array[v_local::date, v_local::date + 1] loop
      continue when v_last.starts_on >= v_day
        or v_day = v_local::date and v_last.id is null
        or v_day > v_local::date and v_local::time < time '10:00';
      v_fixtures := public.day_fixtures(v_day, p_now, public.app_setting('cup_day_matches'));
      exit when v_fixtures is not null;
    end loop;
  end if;
  if v_fixtures is null then
    return false;
  end if;

  insert into public.cup_rounds (cup_id, number, starts_on)
  values (p_cup.id, coalesce(v_last.number, 0) + 1, v_day)
  returning id into v_round_id;
  insert into public.cup_round_fixtures (round_id, fixture_id, home, draw, away, original_kickoff_at)
  select v_round_id, f.id, o.home, o.draw, o.away, f.kickoff_at
    from public.fixtures f
    join public.odds o on o.fixture_id = f.id
   where f.id = any (v_fixtures);
  if v_last.id is null then
    perform public.add_cup_event(user_id, 'started', p_cup)
       from public.cup_members where cup_id = p_cup.id and joined_at is not null;
  end if;
  return true;
end;
$$;

-- For every cup. One that found no players in time is called off. A failing cup
-- does not stop the others. Safe to repeat.
create function public.open_cup_rounds(p_now timestamptz default now())
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cup public.cups;
  v_opened integer := 0;
  v_failed integer := 0;
begin
  if public.app_setting('cups_enabled') = 0 then
    return jsonb_build_object('opened', 0, 'failed', 0);
  end if;
  perform pg_advisory_xact_lock(hashtext('open_cup_rounds'));
  for v_cup in select * from public.cups where finished_at is null order by created_at loop
    begin
      -- Together with joining and leaving.
      perform 1 from public.cups where id = v_cup.id for update;
      continue when not found;
      if public.open_cup_round(v_cup, p_now) then
        v_opened := v_opened + 1;
      elsif v_cup.created_at < p_now - make_interval(days => public.app_setting('cup_waiting_days'))
            and public.cup_size(v_cup.id) < public.app_setting('cup_min_players')
            and not exists (select 1 from public.cup_rounds where cup_id = v_cup.id) then
        perform public.add_cup_event(user_id, 'called_off', v_cup)
           from public.cup_members where cup_id = v_cup.id and joined_at is not null;
        delete from public.cups where id = v_cup.id;
      end if;
    exception when others then
      v_failed := v_failed + 1;
      raise warning 'no round was opened for cup %: % (%)', v_cup.id, sqlerrm, sqlstate;
    end;
  end loop;
  return jsonb_build_object('opened', v_opened, 'failed', v_failed);
end;
$$;

-- ---------------------------------------------------------------------------
-- Closing
-- ---------------------------------------------------------------------------

-- Without a single hit nobody wins.
create function public.finish_cup(p_cup_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cup public.cups;
begin
  update public.cup_members m
     set place = t.place, is_winner = t.place = 1 and t.points > 0
    from public.cup_table(p_cup_id) t
   where m.cup_id = p_cup_id and m.user_id = t.user_id;
  update public.cups set finished_at = now(), code = null where id = p_cup_id returning * into v_cup;
  perform public.add_cup_event(user_id, case when is_winner then 'won' else 'over' end, v_cup, place)
     from public.cup_members where cup_id = p_cup_id and joined_at is not null;
end;
$$;

-- Records the results, closes the rounds whose matches are all decided, and the cup
-- after its last one. A failing round does not stop the others. Safe to repeat.
create function public.settle_cup_rounds()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_round public.cup_rounds;
  v_cup public.cups;
  v_finished integer := 0;
  v_failed integer := 0;
begin
  perform pg_advisory_xact_lock(hashtext('settle_cup_rounds'));
  for v_round in
    select * from public.cup_rounds
     where finished_at is null and now() >= public.cup_round_closes_at(id)
     order by starts_on, id
  loop
    begin
      select * into v_cup from public.cups where id = v_round.cup_id for update;
      perform 1 from public.cup_rounds where id = v_round.id for update;
      continue when not found;
      -- Without a tip nobody waits for the results.
      if exists (select 1 from public.cup_entries where round_id = v_round.id) then
        update public.cup_round_fixtures cf
           set result = x.result
          from (
            select f.id, public.match_result(
                     f,
                     o.original_kickoff_at + make_interval(hours => v_cup.postponed_wait_hours),
                     (select max(t.submitted_at) from public.cup_tips t
                       where t.round_id = v_round.id and t.fixture_id = f.id)
                   ) as result
              from public.cup_round_fixtures o
              join public.fixtures f on f.id = o.fixture_id
             where o.round_id = v_round.id and o.result is null
          ) x
         where cf.round_id = v_round.id and cf.fixture_id = x.id and x.result is not null;
        continue when exists (
          select 1 from public.cup_round_fixtures where round_id = v_round.id and result is null);
      end if;
      update public.cup_rounds set finished_at = now() where id = v_round.id;
      v_finished := v_finished + 1;
      if (select count(*) from public.cup_rounds
           where cup_id = v_cup.id and finished_at is not null) >= v_cup.length then
        perform public.finish_cup(v_cup.id);
      end if;
    exception when others then
      v_failed := v_failed + 1;
      raise warning 'cup round % was not closed: % (%)', v_round.id, sqlerrm, sqlstate;
    end;
  end loop;
  return jsonb_build_object('finished', v_finished, 'failed', v_failed);
end;
$$;

-- ---------------------------------------------------------------------------
-- The same as before, with the cups
-- ---------------------------------------------------------------------------

-- The page of a link: also what the cup is called.
create or replace function public.get_invite(p_code text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
  select jsonb_build_object('kind', i.kind, 'nickname', p.nickname, 'avatar_key', p.avatar_key)
         || case when i.kind = 'team' then (
              select jsonb_build_object(
                       'team_name', t.name,
                       'member_count', (select count(*) from public.team_members m
                                         where m.team_id = t.id and m.left_at is null),
                       'max_members', public.app_setting('team_max_members'))
                from public.teams t where t.id = i.team_id)
            else '{}'::jsonb end
    from public.invites i
    join public.public_profiles p on p.id = i.user_id
   where i.code = lower(btrim(p_code))
     and (i.kind = 'friend' or (public.find_team_invite(p_code, auth.uid())).code is not null)), (
  select jsonb_build_object(
           'kind', 'cup',
           'nickname', p.nickname,
           'avatar_key', p.avatar_key,
           'cup_name', c.name,
           'trophy', c.trophy,
           'member_count', public.cup_size(c.id),
           'max_members', public.app_setting('cup_max_players'))
    from public.cups c
    join public.public_profiles p on p.id = c.organiser_id
   where c.id = public.find_cup_by_code(p_code, auth.uid())));
$$;

-- Whatever is wrong with the code, the registration goes on.
create or replace function public.redeem_invite_on_confirmation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_code text := new.raw_user_meta_data ->> 'invite_code';
begin
  if public.join_team_by_code(v_code, new.id) = 'invalid'
     and public.join_cup_by_code(v_code, new.id) = 'invalid' then
    perform public.request_from_inviter(v_code, new.id);
  end if;
  return null;
exception when others then
  raise warning 'the invite of % was not redeemed: % (%)', new.id, sqlerrm, sqlstate;
  return null;
end;
$$;

create or replace function public.due_reminder(p_user_id uuid, p_now timestamptz default now())
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select x.code
    from (
      select 1 as rank, 'team_match' as code
        from public.team_members m
        join public.team_match_sides s on s.team_id = m.team_id
        join public.team_rounds r on r.id = s.round_id
        cross join lateral (select public.team_round_closes_at(r.id) as at) c
       where m.user_id = p_user_id and m.left_at is null and r.finished_at is null
         and public.app_setting('teams_enabled') = 1
         and p_now >= c.at - interval '24 hours' and p_now < c.at
         and public.can_tip_for_team(r.id, m.team_id, p_user_id)
         and not exists (select 1 from public.team_entries e where e.round_id = r.id and e.user_id = p_user_id)
      union all
      select 2, 'cup'
        from public.cup_members m
        join public.cup_rounds r on r.cup_id = m.cup_id and r.finished_at is null
        cross join lateral (select public.cup_round_closes_at(r.id) as at) c
       where m.user_id = p_user_id and m.joined_at is not null
         and public.setting_on_for('cups_enabled', p_user_id)
         and p_now >= c.at - interval '24 hours' and p_now < c.at
         and not exists (select 1 from public.cup_entries e where e.round_id = r.id and e.user_id = p_user_id)
      union all
      select 3, 'machine'
        from public.machine_rounds r
        cross join lateral (select public.machine_round_closes_at(r.id) as at) c
       where r.week is not null and r.finished_at is null
         and public.setting_on_for('machine_enabled', p_user_id)
         and p_now >= c.at - interval '24 hours' and p_now < c.at
         and not exists (select 1 from public.machine_entries e where e.round_id = r.id and e.user_id = p_user_id)
      union all
      select 4, 'daily_question'
        from public.daily_questions q
       where q.status = 'open'
         and public.setting_on_for('daily_question_enabled', p_user_id)
         and p_now >= q.closes_at - interval '3 hours' and p_now < q.closes_at
         and not exists (
           select 1 from public.daily_question_answers a where a.question_id = q.id and a.user_id = p_user_id)
    ) x
   order by x.rank
   limit 1;
$$;

create or replace function public.last_active_at(p_user_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(
    (select max(created_at) from public.tickets where user_id = p_user_id),
    (select max(created_at) from public.reward_grants where user_id = p_user_id),
    (select max(submitted_at) from public.challenge_tips where user_id = p_user_id),
    (select max(submitted_at) from public.team_tips where user_id = p_user_id),
    (select max(submitted_at) from public.cup_tips where user_id = p_user_id),
    (select max(joined_at) from public.team_members where user_id = p_user_id));
$$;

-- ---------------------------------------------------------------------------
-- Privileges and schedule
-- ---------------------------------------------------------------------------
revoke all on function
  public.cup_round_closes_at(uuid),
  public.cup_size(uuid),
  public.cup_round_scores(uuid),
  public.cup_table(uuid),
  public.add_cup_event(uuid, text, public.cups, integer),
  public.cup_caller(),
  public.is_cup_joinable(uuid),
  public.is_cup_free_of_blocks(uuid, uuid),
  public.cup_to_json(uuid, uuid),
  public.list_cups(),
  public.get_cup_round(uuid),
  public.get_cup_wins(uuid),
  public.add_cup(uuid, uuid, integer, uuid, text, integer, text, integer),
  public.cup_refusal(uuid),
  public.create_cup(uuid, text, integer, text, integer),
  public.repeat_cup(uuid),
  public.invite_to_cup(uuid, uuid),
  public.add_cup_player(uuid, uuid),
  public.answer_cup_invitation(uuid, boolean),
  public.find_cup_by_code(text, uuid),
  public.join_cup_by_code(text, uuid),
  public.join_cup(text),
  public.leave_cup(uuid),
  public.submit_cup_tips(uuid, jsonb),
  public.day_fixtures(date, timestamptz, integer),
  public.open_cup_round(public.cups, timestamptz),
  public.open_cup_rounds(timestamptz),
  public.finish_cup(uuid),
  public.settle_cup_rounds()
  from public, anon, authenticated, service_role;
grant execute on function
  public.list_cups(),
  public.get_cup_round(uuid),
  public.get_cup_wins(uuid),
  public.create_cup(uuid, text, integer, text, integer),
  public.repeat_cup(uuid),
  public.invite_to_cup(uuid, uuid),
  public.answer_cup_invitation(uuid, boolean),
  public.join_cup(text),
  public.leave_cup(uuid),
  public.submit_cup_tips(uuid, jsonb)
  to authenticated;

-- Shortly after each download of the matches, and together with the other games.
select cron.schedule('open-cup-rounds', '11-59/15 * * * *', 'select public.open_cup_rounds()');
select cron.schedule('settle-cup-rounds', '3-59/5 * * * *', 'select public.settle_cup_rounds()');
