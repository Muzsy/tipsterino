-- "Több vagy kevesebb?" (more or less): a quick quiz about the tables of the leagues,
-- against the machine or up to seven friends. Two halves of five questions: does the next
-- club have more goals, wins and so on than the one before it, or fewer?
-- Contract is verified by supabase/sql_checks/more_less_checks.sql.
-- See docs/core_logic/more_less.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('more_less_enabled', 0, 0, 2,
   'Több vagy kevesebb? (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);
insert into public.app_settings (key, value, min_value, max_value, description) values
  ('more_less_machine_per_day', 3, 0, 1000, 'Több vagy kevesebb?: ennyit játszhat egy játékos egy nap a gép ellen'),
  ('member_more_less_machine_per_day', 10, 0, 1000, 'Több vagy kevesebb?: ennyit játszhat egy klubtag egy nap a gép ellen'),
  ('more_less_answer_hours', 24, 1, 168, 'Több vagy kevesebb?: ennyi óráig pótolhatja, aki nem volt itt'),
  ('more_less_lobby_seconds', 120, 30, 600, 'Több vagy kevesebb?: legfeljebb ennyi másodpercig várunk az itt lévő barátokra'),
  ('more_less_question_seconds', 10, 5, 60, 'Több vagy kevesebb?: barátok ellen ennyi másodperc van egy kérdésre'),
  ('more_less_repeat_days', 30, 0, 365, 'Több vagy kevesebb?: ennyi napig nem jön elő újra ugyanaz a párosítás'),
  ('more_less_min_matches', 6, 1, 38,
   'Több vagy kevesebb?: ennyi meccs alatt az előző szezonról kérdez');

-- ---------------------------------------------------------------------------
-- The season before
-- ---------------------------------------------------------------------------

create table public.previous_league_tables (
  league_id integer primary key references public.leagues (id) on delete cascade,
  season integer not null,
  standings jsonb not null default '[]' check (jsonb_typeof(standings) = 'array'),
  scorers jsonb not null default '[]' check (jsonb_typeof(scorers) = 'array'),
  synced_at timestamptz not null
);
comment on table public.previous_league_tables is
  'The final standings and top scorers of the season before the one in league_tables.';

alter table public.leagues add column previous_table_requested_at timestamptz;
comment on column public.leagues.previous_table_requested_at is
  'When the table of the season before was last asked for, successfully or not.';

alter table public.previous_league_tables enable row level security;
revoke all on table public.previous_league_tables from public, anon, authenticated, service_role;
grant select, insert, update on table public.previous_league_tables to service_role;

-- What the game still misses, a few at a time. Once a season for each league; one that the
-- source does not have is asked for again after a week.
create function public.claim_previous_tables_due()
returns table (league_id integer, season integer)
language sql
security definer
set search_path = ''
as $$
  update public.leagues l
     set previous_table_requested_at = now()
    from (
      select t.league_id, t.season - 1 as season
        from public.league_tables t
        join public.leagues x on x.id = t.league_id and x.is_enabled
        left join public.previous_league_tables p on p.league_id = t.league_id
       where public.app_setting('match_data_enabled') = 1
         and (select s.value from public.app_settings s where s.key = 'more_less_enabled') > 0
         and p.season is distinct from t.season - 1
         and coalesce(x.previous_table_requested_at, '-infinity') <= now() - interval '7 days'
       order by t.league_id
       limit 5) d
   where l.id = d.league_id
  returning l.id, d.season;
$$;

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.more_less_games (
  id uuid primary key default gen_random_uuid(),
  mode text not null check (mode in ('machine', 'friends')),
  created_by uuid not null references public.profiles (id) on delete cascade,
  request_id uuid not null,
  -- Null for any.
  league_id integer references public.leagues (id) on delete set null,
  -- Whether it asks about the season before. Never mixed within a game.
  is_previous boolean not null default false,
  -- lobby: the creator waits for the friends who are here.
  status text not null check (status in ('lobby', 'playing', 'finished', 'cancelled', 'expired')),
  created_at timestamptz not null default now(),
  lobby_ends_at timestamptz,
  -- Until when somebody who was not here can play.
  expires_at timestamptz not null,
  closed_at timestamptz,
  unique (created_by, request_id),
  check ((status = 'lobby') = (lobby_ends_at is not null)),
  check ((closed_at is null) = (status in ('lobby', 'playing')))
);
create index more_less_games_creator_idx on public.more_less_games (created_by, created_at desc);
create index more_less_games_open_idx on public.more_less_games (expires_at) where closed_at is null;
create index more_less_games_closed_idx on public.more_less_games (closed_at) where status = 'finished';

create table public.more_less_players (
  game_id uuid not null references public.more_less_games (id) on delete cascade,
  -- 1 is who created it.
  seat smallint not null check (seat between 1 and 8),
  -- Null for the machine.
  user_id uuid references public.profiles (id) on delete cascade,
  status text not null check (status in ('invited', 'joined', 'playing', 'done', 'declined', 'missed')),
  -- Was here when the game was created.
  is_here boolean not null default false,
  -- Who play at the same time. Everybody who plays later is alone.
  party smallint,
  is_live boolean not null default false,
  -- The question to answer. Without turn_ends_at a friend has not asked for it yet.
  turn smallint not null default 1,
  turn_ends_at timestamptz,
  -- Questions left without an answer in a row.
  missed smallint not null default 0,
  goals smallint not null default 0,
  place smallint,
  xp integer not null default 0,
  primary key (game_id, seat),
  unique (game_id, user_id),
  check ((party is null) = (status not in ('playing', 'done')))
);
create index more_less_players_user_idx on public.more_less_players (user_id, game_id);

-- A half: five questions about six clubs or players, each compared to the one before it.
-- The third one is for a draw.
create table public.more_less_rounds (
  game_id uuid not null references public.more_less_games (id) on delete cascade,
  round smallint not null check (round between 1 and 3),
  league_id integer not null,
  league_name text not null,
  topic text not null,
  -- [{"id", "name", "club", "value"}]
  items jsonb not null check (jsonb_array_length(items) = 6),
  primary key (game_id, round)
);

create table public.more_less_answers (
  game_id uuid not null,
  turn smallint not null check (turn between 1 and 15),
  seat smallint not null,
  -- Null when the time ran out.
  answer text check (answer in ('more', 'less')),
  is_captain boolean not null default false,
  -- Null until it is counted.
  goals smallint,
  primary key (game_id, turn, seat),
  foreign key (game_id, seat) references public.more_less_players (game_id, seat) on delete cascade
);

alter table public.more_less_games enable row level security;
alter table public.more_less_players enable row level security;
alter table public.more_less_rounds enable row level security;
alter table public.more_less_answers enable row level security;
revoke all on table public.more_less_games, public.more_less_players,
                    public.more_less_rounds, public.more_less_answers
  from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------

create index user_events_more_less_idx
  on public.user_events ((payload ->> 'game_id')) where type = 'more_less';

create function public.add_more_less_event(p_user_id uuid, p_code text, p_game_id uuid, p_xp integer default null)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.user_events (user_id, type, code, amount, payload)
  values (p_user_id, 'more_less', p_code, nullif(p_xp, 0), jsonb_build_object('game_id', p_game_id));
$$;

create function public.delete_more_less_events()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.user_events where type = 'more_less' and payload ->> 'game_id' = old.id::text;
  return null;
end;
$$;
create trigger more_less_games_delete_events
  after delete on public.more_less_games
  for each row execute function public.delete_more_less_events();

-- An invitation that nobody can accept any more is not news.
create function public.delete_more_less_invitation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.user_events
   where type = 'more_less' and payload ->> 'game_id' = new.game_id::text and user_id = new.user_id
     and code in ('invited', 'invited_live');
  return null;
end;
$$;
create trigger more_less_players_delete_invitation
  after update of status on public.more_less_players
  for each row when (new.status in ('declined', 'missed'))
  execute function public.delete_more_less_invitation();

-- A deleted account takes its games against one opponent along.
create function public.delete_lonely_more_less_game()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.more_less_games g
   where g.id = old.game_id
     and (select count(*) from public.more_less_players p where p.game_id = g.id) < 2;
  return null;
end;
$$;
create trigger more_less_players_delete_lonely
  after delete on public.more_less_players
  for each row execute function public.delete_lonely_more_less_game();

-- Of the two alone. In a larger company both stay, without the name of the other.
create function public.delete_open_more_less_of_blocked()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.more_less_games g
   where g.closed_at is null and g.mode = 'friends'
     and (select count(*) = 2 and count(*) filter (where p.user_id in (new.blocker_id, new.blocked_id)) = 2
            from public.more_less_players p where p.game_id = g.id);
  return null;
end;
$$;
create trigger blocks_delete_open_more_less
  after insert on public.blocks
  for each row execute function public.delete_open_more_less_of_blocked();

-- ---------------------------------------------------------------------------
-- The questions
-- ---------------------------------------------------------------------------

create function public.more_less_topics()
returns text[]
language sql
immutable
set search_path = ''
as $$
  select array['goals_for', 'goals_against', 'won', 'drawn', 'lost', 'points',
               'home_goals', 'away_goals', 'home_won', 'away_won', 'last5_goals', 'scorer_goals'];
$$;

-- The table a game can ask about; none while there are too few matches in this season.
create function public.more_less_table(p_league_id integer, p_is_previous boolean)
returns table (season integer, standings jsonb, scorers jsonb)
language sql
stable
security definer
set search_path = ''
as $$
  select p.season, p.standings, p.scorers
    from public.previous_league_tables p
    join public.league_tables t on t.league_id = p.league_id and t.season = p.season + 1
   where p_is_previous and p.league_id = p_league_id and jsonb_array_length(p.standings) >= 8
  union all
  select t.season, t.standings, t.scorers
    from public.league_tables t
   where not p_is_previous and t.league_id = p_league_id and jsonb_array_length(t.standings) >= 8
     and (select percentile_disc(0.5) within group (order by (s ->> 'played')::integer)
            from jsonb_array_elements(t.standings) s) >= public.app_setting('more_less_min_matches');
$$;

-- [{"id", "name", "club", "value"}] of a topic, or null when it is not good for questions.
create function public.more_less_values(p_league_id integer, p_is_previous boolean, p_topic text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_table record;
  v_values jsonb;
begin
  select * into v_table from public.more_less_table(p_league_id, p_is_previous);
  if not found or p_topic = 'last5_goals' and p_is_previous then
    return null;
  end if;
  if p_topic = 'scorer_goals' then
    select jsonb_agg(jsonb_build_object('id', x.id, 'name', x.name, 'club', x.club, 'value', x.value))
      into v_values
      from (select distinct on (id) (s ->> 'player_id')::bigint as id, s ->> 'player' as name,
                   s ->> 'club' as club, (s ->> 'goals')::integer as value
              from jsonb_array_elements(v_table.scorers) s order by id, value desc) x;
  else
    with clubs as (
      -- Some leagues list a club twice, for the first phase and for the second.
      select distinct on (id) (s ->> 'club_id')::bigint as id, s ->> 'club' as name,
             (s ->> 'played')::integer as played, s as numbers
        from jsonb_array_elements(v_table.standings) s
       order by id, played desc
    ), last5 as (
      select g.club_id, sum(g.goals)::integer as goals
        from (select f.club_id, f.goals,
                     row_number() over (partition by f.club_id order by f.kickoff_at desc) as n
                from (select home_club_id as club_id, home_goals as goals, kickoff_at from public.fixtures
                       where league_id = p_league_id and season = v_table.season and home_goals is not null
                      union all
                      select away_club_id, away_goals, kickoff_at from public.fixtures
                       where league_id = p_league_id and season = v_table.season and away_goals is not null) f) g
       where g.n <= 5 and p_topic = 'last5_goals'
       group by g.club_id having count(*) = 5
    ), counted as (
      select c.id, c.name,
             case when p_topic = 'last5_goals' then l.goals else (c.numbers ->> p_topic)::integer end as value
        from clubs c left join last5 l on l.club_id = c.id
       -- Whoever has played much less is not a fair question.
       where c.played >= (select percentile_disc(0.5) within group (order by played) from clubs) - 2
    )
    select jsonb_agg(jsonb_build_object('id', id, 'name', name, 'club', name, 'value', value))
      into v_values from counted where value is not null;
  end if;
  return case when (select count(*) >= 8 and count(distinct e -> 'value') >= 5
                      from jsonb_array_elements(v_values) e) then v_values end;
end;
$$;

create function public.more_less_pair(p_a jsonb, p_b jsonb)
returns text
language sql
immutable
set search_path = ''
as $$
  select least((p_a ->> 'id')::bigint, (p_b ->> 'id')::bigint) || '-'
         || greatest((p_a ->> 'id')::bigint, (p_b ->> 'id')::bigint);
$$;

-- Six of the values in a row, or null. Neighbours are never equal and no pair is in
-- p_seen; they get closer to each other, so the questions get harder.
create function public.more_less_chain(p_values jsonb, p_seen text[])
returns jsonb
language plpgsql
volatile
set search_path = ''
as $$
declare
  v_chain jsonb;
  v_last jsonb;
  v_next jsonb;
begin
  for v_attempt in 1..20 loop
    select e into v_last from jsonb_array_elements(p_values) e order by random() limit 1;
    v_chain := jsonb_build_array(v_last);
    for v_step in 1..5 loop
      select x.item into v_next
        from (select e as item,
                     -- 0 is the farthest, 1 the closest.
                     percent_rank() over (
                       order by abs((e ->> 'value')::integer - (v_last ->> 'value')::integer) desc) as rank
                from jsonb_array_elements(p_values) e
               where e -> 'value' <> v_last -> 'value'
                 and not exists (select 1 from jsonb_array_elements(v_chain) c where c -> 'id' = e -> 'id')
                 and public.more_less_pair(e, v_last) <> all (p_seen)) x
       order by greatest((v_step - 1) * 0.15 - x.rank, x.rank - (v_step - 1) * 0.15 - 0.4, 0), random()
       limit 1;
      exit when not found;
      v_chain := v_chain || v_next;
      v_last := v_next;
    end loop;
    if jsonb_array_length(v_chain) = 6 then
      return v_chain;
    end if;
  end loop;
  return null;
end;
$$;

-- Draws the questions of a half. Nobody gets a pair they had lately, nor, if it can be
-- helped, a topic of their last game. False when there is nothing to ask about.
create function public.draw_more_less_round(p_game_id uuid, p_round integer)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_game public.more_less_games;
  v_users uuid[];
  v_last_topics text[];
  v_try record;
  v_values jsonb;
  v_items jsonb;
  v_seen text[];
begin
  select * into v_game from public.more_less_games where id = p_game_id;
  select array_agg(p.user_id) into v_users
    from public.more_less_players p where p.game_id = p_game_id and p.user_id is not null;
  select coalesce(array_agg(distinct r.topic), '{}') into v_last_topics
    from unnest(v_users) as u(id)
    cross join lateral (
      select g.id from public.more_less_players p
        join public.more_less_games g on g.id = p.game_id
       where p.user_id = u.id and g.id <> p_game_id
       order by g.created_at desc limit 1) last
    join public.more_less_rounds r on r.game_id = last.id;

  -- When every pair was seen, better an old one than no game.
  for v_repeats in 0..1 loop
    for v_try in
      select l.id as league_id, l.name, s.is_previous, t.topic
        from public.leagues l
        cross join lateral (
          select b.is_previous
            from (values (false), (true)) as b(is_previous)
           where (p_round = 1 or b.is_previous = v_game.is_previous)
             and exists (select 1 from public.more_less_table(l.id, b.is_previous))
           order by b.is_previous limit 1) s
        cross join lateral unnest(public.more_less_topics()) as t(topic)
       where l.is_enabled and (v_game.league_id is null or l.id = v_game.league_id)
         and not exists (select 1 from public.more_less_rounds r
                          where r.game_id = p_game_id and r.topic = t.topic)
       order by (t.topic = any (v_last_topics)), random()
    loop
      v_values := public.more_less_values(v_try.league_id, v_try.is_previous, v_try.topic);
      continue when v_values is null;
      select coalesce(array_agg(distinct public.more_less_pair(r.items -> n, r.items -> (n + 1))), '{}')
        into v_seen
        from public.more_less_players p
        join public.more_less_games g on g.id = p.game_id
        join public.more_less_rounds r on r.game_id = g.id and r.topic = v_try.topic
        cross join generate_series(0, 4) as n
       where v_repeats = 0 and p.user_id = any (v_users)
         and g.created_at > now() - make_interval(days => public.app_setting('more_less_repeat_days'));
      v_items := public.more_less_chain(v_values, v_seen);
      continue when v_items is null;
      insert into public.more_less_rounds (game_id, round, league_id, league_name, topic, items)
      values (p_game_id, p_round, v_try.league_id, v_try.name, v_try.topic, v_items);
      if p_round = 1 then
        update public.more_less_games set is_previous = v_try.is_previous where id = p_game_id;
      end if;
      return true;
    end loop;
  end loop;
  return false;
end;
$$;

create function public.more_less_right_answer(p_game_id uuid, p_turn integer)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select case when (r.items -> (n + 1) ->> 'value')::integer > (r.items -> n ->> 'value')::integer
              then 'more' else 'less' end
    from public.more_less_rounds r cross join (select (p_turn - 1) % 5 as n) x
   where r.game_id = p_game_id and r.round = (p_turn - 1) / 5 + 1;
$$;

-- ---------------------------------------------------------------------------
-- The game
-- ---------------------------------------------------------------------------

-- Ends a game that nobody plays any more. p_party has just seen the result.
create function public.finish_more_less(p_game_id uuid, p_party integer default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_game public.more_less_games;
  v_player public.more_less_players;
  v_players integer;
  v_winners integer;
  v_is_won boolean;
  v_xp integer;
begin
  if exists (select 1 from public.more_less_players
              where game_id = p_game_id and status in ('invited', 'joined', 'playing')) then
    return;
  end if;
  update public.more_less_players p
     set place = r.place
    from (select seat, rank() over (order by goals desc) as place
            from public.more_less_players where game_id = p_game_id and status = 'done') r
   where p.game_id = p_game_id and p.seat = r.seat;
  select count(*), count(*) filter (where place = 1) into v_players, v_winners
    from public.more_less_players where game_id = p_game_id and status = 'done';
  update public.more_less_games
     set status = case when v_players < 2 then 'expired' else 'finished' end, closed_at = clock_timestamp()
   where id = p_game_id
  returning * into v_game;
  if v_players < 2 then
    perform public.add_more_less_event(p.user_id, 'expired', p_game_id)
       from public.more_less_players p where p.game_id = p_game_id and p.status = 'done';
    return;
  end if;

  for v_player in
    select * from public.more_less_players
     where game_id = p_game_id and status = 'done' and user_id is not null order by user_id
  loop
    -- Two can draw; of more, all who are first have won.
    v_is_won := v_player.place = 1 and v_player.goals > 0 and not (v_players = 2 and v_winners = 2);
    v_xp := 0;
    -- Shared with the penalty duels: the first win of the day in any quick game.
    if v_is_won and public.app_setting('penalty_first_win_xp') > 0 then
      insert into public.xp_ledger (user_id, source, reference_id, amount)
      values (v_player.user_id, 'penalty', 'first_win:' || public.game_day(now()),
              public.app_setting('penalty_first_win_xp'))
      on conflict do nothing
      returning amount into v_xp;
      v_xp := coalesce(v_xp, 0);
      update public.more_less_players set xp = v_xp where game_id = p_game_id and seat = v_player.seat;
    end if;
    if v_player.party is distinct from p_party then
      perform public.add_more_less_event(
        v_player.user_id,
        case when v_is_won then 'won' when v_players = 2 and v_winners = 2 then 'draw' else 'lost' end,
        p_game_id, v_xp);
    end if;
  end loop;
end;
$$;

-- Counts the question of a party once everybody has answered it, or with p_is_over what
-- there is, and gives them the next one. The caller holds the row of the game.
create function public.resolve_more_less_turn(p_game_id uuid, p_party integer, p_is_over boolean default false)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- For the numbers to grow on the screen, before the time of the next question starts.
  c_pause constant interval := interval '6 seconds';
  c_half_time constant interval := interval '12 seconds';
  -- Whoever left is not waited for.
  c_missed constant integer := 2;
  -- How often the machine is right.
  c_machine constant numeric := 0.62;
  v_mode text;
  v_turn integer;
  v_right text;
  v_is_live boolean;
  v_is_tied boolean;
  v_has_extra boolean;
begin
  select mode into v_mode from public.more_less_games where id = p_game_id;
  select min(turn), bool_or(is_live) into v_turn, v_is_live
    from public.more_less_players where game_id = p_game_id and party = p_party and status = 'playing';
  if v_turn is null or not p_is_over and exists (
    select 1 from public.more_less_players p
     where p.game_id = p_game_id and p.party = p_party and p.status = 'playing'
       and p.user_id is not null and p.missed < c_missed
       and not exists (select 1 from public.more_less_answers a
                        where a.game_id = p_game_id and a.turn = v_turn and a.seat = p.seat)) then
    return;
  end if;
  v_right := public.more_less_right_answer(p_game_id, v_turn);

  insert into public.more_less_answers (game_id, turn, seat, answer, is_captain)
  select p_game_id, v_turn, p.seat,
         case when p.user_id is null then
           case when random() < c_machine then v_right when v_right = 'more' then 'less' else 'more' end end,
         -- The machine wears the armband once a half too.
         p.user_id is null and v_turn <= 10 and random() < 1.0 / (5 - (v_turn - 1) % 5)
           and not exists (select 1 from public.more_less_answers a
                            where a.game_id = p_game_id and a.seat = p.seat and a.is_captain
                              and (a.turn - 1) / 5 = (v_turn - 1) / 5)
    from public.more_less_players p
   where p.game_id = p_game_id and p.party = p_party and p.status = 'playing'
  on conflict do nothing;
  update public.more_less_answers a
     set goals = case when a.answer is distinct from v_right then 0 when a.is_captain then 2 else 1 end
    from public.more_less_players p
   where p.game_id = p_game_id and p.party = p_party and p.status = 'playing'
     and a.game_id = p_game_id and a.turn = v_turn and a.seat = p.seat;
  update public.more_less_players p
     set goals = p.goals + a.goals,
         missed = case when a.answer is null then p.missed + 1 else 0 end,
         turn = v_turn + 1,
         turn_ends_at = case when v_is_live then
           clock_timestamp() + case when v_turn = 5 then c_half_time else c_pause end
           + make_interval(secs => public.app_setting('more_less_question_seconds')) end
    from public.more_less_answers a
   where p.game_id = p_game_id and p.party = p_party and p.status = 'playing'
     and a.game_id = p_game_id and a.turn = v_turn and a.seat = p.seat;

  if v_turn < 10 then
    return;
  end if;
  -- A draw goes on only when both sides see it at the same time.
  select count(*) = 2 and count(distinct goals) = 1 and count(distinct party) = 1
         and bool_and(is_live or v_mode = 'machine')
    into v_is_tied
    from public.more_less_players where game_id = p_game_id and status <> 'declined';
  if v_is_tied and v_turn < 15 then
    v_has_extra := v_turn > 10 or public.draw_more_less_round(p_game_id, 3);
    if v_has_extra then
      return;
    end if;
  end if;
  update public.more_less_players
     set status = 'done', turn_ends_at = null
   where game_id = p_game_id and party = p_party and status = 'playing';
  perform public.finish_more_less(p_game_id, p_party);
end;
$$;

-- Starts it with those who are in the lobby; the others can play later.
create function public.begin_more_less_game(p_game_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_is_live boolean;
begin
  update public.more_less_games set status = 'playing', lobby_ends_at = null where id = p_game_id;
  select count(*) > 1 into v_is_live
    from public.more_less_players where game_id = p_game_id and status = 'joined';
  update public.more_less_players
     set status = 'playing', party = 1, is_live = v_is_live,
         turn_ends_at = case when v_is_live then
           clock_timestamp() + interval '4 seconds'
           + make_interval(secs => public.app_setting('more_less_question_seconds')) end
   where game_id = p_game_id and status = 'joined';
end;
$$;

-- What the time decides about one game. Returns it as it is then, locked.
create function public.update_more_less_game(p_game_id uuid)
returns public.more_less_games
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- An answer sent in the last moment still arrives.
  c_grace constant interval := interval '1 second';
  -- While somebody is there, their app asks every second.
  c_left_alone constant interval := interval '1 minute';
  v_game public.more_less_games;
  v_party record;
  v_now timestamptz;
begin
  select * into v_game from public.more_less_games where id = p_game_id for update;
  if not found or v_game.closed_at is not null then
    return v_game;
  end if;
  v_now := clock_timestamp();

  if v_game.status = 'lobby' and v_now >= v_game.lobby_ends_at then
    if exists (select 1 from public.player_presence
                where user_id = v_game.created_by and seen_at > v_now - interval '15 seconds') then
      perform public.begin_more_less_game(p_game_id);
    else
      update public.more_less_games
         set status = 'cancelled', closed_at = v_now, lobby_ends_at = null where id = p_game_id;
      update public.more_less_players
         set status = 'missed' where game_id = p_game_id and status in ('invited', 'joined');
    end if;
  elsif v_game.status = 'playing' then
    for v_party in
      select party, max(turn_ends_at) as ends_at, bool_or(is_live) as is_live
        from public.more_less_players
       where game_id = p_game_id and status = 'playing' and turn_ends_at + c_grace < v_now
       group by party
    loop
      if v_party.is_live and v_party.ends_at + c_left_alone < v_now then
        -- Everybody left: what they have is their result.
        update public.more_less_players set status = 'done', turn_ends_at = null
         where game_id = p_game_id and party = v_party.party and status = 'playing';
        perform public.finish_more_less(p_game_id);
      else
        perform public.resolve_more_less_turn(p_game_id, v_party.party, true);
      end if;
    end loop;
    if v_now >= v_game.expires_at
       and exists (select 1 from public.more_less_games where id = p_game_id and closed_at is null) then
      update public.more_less_players
         set status = case when status = 'playing' then 'done' else 'missed' end, turn_ends_at = null
       where game_id = p_game_id and status in ('invited', 'joined', 'playing') and not is_live;
      perform public.finish_more_less(p_game_id);
    end if;
  end if;
  select * into v_game from public.more_less_games where id = p_game_id;
  return v_game;
end;
$$;

-- Every minute: the games nobody looks at.
create function public.close_more_less_games()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid;
  v_count integer := 0;
begin
  for v_id in
    select g.id from public.more_less_games g
     where g.closed_at is null
       and (g.expires_at <= now() or g.lobby_ends_at <= now()
            or exists (select 1 from public.more_less_players p
                        where p.game_id = g.id and p.turn_ends_at < now() - interval '1 minute'))
     order by g.id
  loop
    begin
      perform public.update_more_less_game(v_id);
      v_count := v_count + 1;
    exception when others then
      raise warning 'more or less game % was not closed: % (%)', v_id, sqlerrm, sqlstate;
    end;
  end loop;
  return v_count;
end;
$$;

-- ---------------------------------------------------------------------------
-- Reading
-- ---------------------------------------------------------------------------

-- A game from the view of one of its players. A number, and what the others said, is told
-- only after the viewer has answered that question.
create function public.more_less_game_to_json(p_game public.more_less_games, p_viewer uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', p_game.id,
    'mode', p_game.mode,
    'status', p_game.status,
    'is_creator', me.seat = 1,
    'is_previous', p_game.is_previous,
    'created_at', p_game.created_at,
    'expires_at', p_game.expires_at,
    'closed_at', p_game.closed_at,
    'my_status', me.status,
    'is_live', me.is_live,
    'result', case when p_game.status = 'finished' and me.status = 'done' then
      case when s.players = 2 and s.winners = 2 then 'draw'
           when me.place = 1 and me.goals > 0 then 'won' else 'lost' end end,
    'xp', me.xp,
    'next_win_xp', public.next_penalty_win_xp(p_viewer),
    'players', (
      select jsonb_agg(jsonb_build_object(
               'seat', p.seat, 'is_me', p.seat = me.seat, 'is_machine', p.user_id is null,
               'id', o.id, 'nickname', o.nickname, 'avatar_key', o.avatar_key,
               'status', p.status, 'is_here', p.is_here, 'place', p.place,
               'has_answered', p.party = me.party and v.is_open and exists (
                 select 1 from public.more_less_answers a
                  where a.game_id = p_game.id and a.seat = p.seat and a.turn = me.turn))
               order by p.seat <> me.seat, p.seat)
        from public.more_less_players p
        left join public.public_profiles o on o.id = p.user_id
       where p.game_id = p_game.id),
    -- One that is still to come has its topic, without the clubs.
    'rounds', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'round', r.round, 'topic', r.topic, 'league', r.league_name,
               'items', (
                 select coalesce(jsonb_agg(
                          case when i.n - 1 <= v.seen - 5 * (r.round - 1) then i.item
                               else i.item - 'value' end order by i.n), '[]'::jsonb)
                   from jsonb_array_elements(r.items) with ordinality as i(item, n)
                  where v.seen + v.is_open::integer > 5 * (r.round - 1)
                    and i.n - 1 <= v.seen + v.is_open::integer - 5 * (r.round - 1)))
               order by r.round), '[]'::jsonb)
        from public.more_less_rounds r
       where r.game_id = p_game.id and v.is_shown
         and 5 * (r.round - 1) <= v.seen and (me.status = 'playing' or 5 * (r.round - 1) < v.seen)),
    'answers', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'turn', a.turn, 'seat', a.seat, 'answer', a.answer,
               'is_captain', a.is_captain, 'goals', a.goals) order by a.turn, a.seat), '[]'::jsonb)
        from public.more_less_answers a
       where a.game_id = p_game.id and a.goals is not null and v.is_shown and a.turn <= v.seen),
    'current', case when me.status = 'playing' and p_game.status = 'playing' then
      jsonb_build_object(
        'turn', me.turn,
        -- Waits until the player asks for it.
        'is_paused', not v.is_open,
        'my_answer', mine.answer,
        'is_captain', coalesce(mine.is_captain, false),
        -- Not the time itself: the clock of a phone may be wrong.
        'ms_left', case when me.turn_ends_at is not null then
          greatest(0, (extract(epoch from me.turn_ends_at - clock_timestamp()) * 1000)::integer) end) end)
    from public.more_less_players me
    left join public.more_less_answers mine
      on mine.game_id = me.game_id and mine.seat = me.seat and mine.turn = me.turn
    cross join lateral (
      select count(*) filter (where p.status = 'done') as players,
             count(*) filter (where p.place = 1) as winners
        from public.more_less_players p where p.game_id = p_game.id) s
    cross join lateral (
      select me.status in ('playing', 'done') as is_shown,
             me.status = 'playing' and p_game.status = 'playing'
               and (p_game.mode = 'machine' or me.turn_ends_at is not null) as is_open,
             me.turn - 1 as seen) v
   where me.game_id = p_game.id and me.user_id = p_viewer
     and (p_game.mode = 'machine' or exists (
       select 1 from public.more_less_players p join public.public_profiles o on o.id = p.user_id
        where p.game_id = p_game.id and p.user_id <> p_viewer));
$$;

create function public.more_less_machine_left(p_user_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(0, public.app_setting('more_less_machine_per_day') - count(*))::integer
    from public.more_less_games g
   where g.created_by = p_user_id and g.mode = 'machine'
     and g.created_at > now() - interval '2 days'
     and public.game_day(g.created_at) = public.game_day(now());
$$;

-- The caller's games: the open ones and those that ended in the last two days.
create function public.get_more_less_games()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_id uuid;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('more_less_enabled') <> 1 then
    return '[]'::jsonb;
  end if;
  for v_id in
    select g.id from public.more_less_games g
      join public.more_less_players p on p.game_id = g.id and p.user_id = v_user_id
     where g.closed_at is null and (g.expires_at <= now() or g.lobby_ends_at <= now())
     order by g.id
  loop
    perform public.update_more_less_game(v_id);
  end loop;
  return coalesce((
    select jsonb_agg(x.game order by x.created_at desc)
      from (select g.created_at, public.more_less_game_to_json(g, v_user_id) as game
              from public.more_less_games g
              join public.more_less_players p on p.game_id = g.id and p.user_id = v_user_id
             where p.status not in ('declined', 'missed')
               and (g.closed_at is null
                    or g.status = 'finished' and g.closed_at > now() - interval '2 days')
             order by g.closed_at desc nulls first, g.created_at desc
             limit 50) x
     where x.game is not null), '[]'::jsonb);
end;
$$;

-- One game, or null. The app asks for a live one every second.
create function public.get_more_less_game(p_game_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_game public.more_less_games;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not exists (select 1 from public.more_less_players where game_id = p_game_id and user_id = v_user_id) then
    return null;
  end if;
  if exists (select 1 from public.more_less_games g
               join public.more_less_players p on p.game_id = g.id and p.user_id = v_user_id
              where g.id = p_game_id and g.closed_at is null and (g.status = 'lobby' or p.is_live)) then
    perform public.see_player(v_user_id);
  end if;
  v_game := public.update_more_less_game(p_game_id);
  return public.more_less_game_to_json(v_game, v_user_id);
end;
$$;

-- With whom and about what the caller can play: {"machine_left", "friends": [{"id",
-- "nickname", "avatar_key", "is_here"}], "leagues": [{"id", "name"}]}.
create function public.get_more_less_options()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('more_less_enabled') <> 1 then
    return jsonb_build_object('machine_left', 0, 'friends', '[]'::jsonb, 'leagues', '[]'::jsonb);
  end if;
  return jsonb_build_object(
    'machine_left', public.more_less_machine_left(v_user_id),
    'friends', (
      select coalesce(jsonb_agg(
               jsonb_build_object('id', p.id, 'nickname', p.nickname, 'avatar_key', p.avatar_key,
                                  'is_here', h.is_here)
               order by h.is_here desc, lower(p.nickname)), '[]'::jsonb)
        from public.friends f
        join public.public_profiles p
          on p.id = case when f.user_id = v_user_id then f.friend_id else f.user_id end
        cross join lateral (select public.is_player_here(p.id) as is_here) h
       where f.status = 'accepted' and v_user_id in (f.user_id, f.friend_id)
         and public.setting_on_for('more_less_enabled', p.id)),
    'leagues', (
      select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'name', l.name)
                                order by l.is_featured desc, l.sort_order, l.name), '[]'::jsonb)
        from public.leagues l
       where l.is_enabled
         and (exists (select 1 from public.more_less_table(l.id, false))
              or exists (select 1 from public.more_less_table(l.id, true)))));
end;
$$;

-- ---------------------------------------------------------------------------
-- Playing
-- ---------------------------------------------------------------------------

-- Starts a game: against the machine without friends, otherwise with one to seven. Those
-- who are here are waited for in a lobby, the others have a day. Returns {"status":
-- "created", "game"} or {"status": "rejected", "reason"} with not_found (switched off),
-- no_data, too_many_games, or with the friend in "friend_id": not_friends, already_open,
-- declined_today.
create function public.start_more_less_game(
  p_request_id uuid,
  p_friend_ids uuid[] default '{}',
  p_league_id integer default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_friends uuid[];
  v_friend uuid;
  v_reason text;
  v_game public.more_less_games;
  v_has_lobby boolean;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  select coalesce(array_agg(distinct f.id order by f.id), '{}') into v_friends
    from unnest(p_friend_ids) as f(id);
  if p_request_id is null or cardinality(v_friends) > 7 or v_user_id = any (v_friends)
     or array_position(v_friends, null) is not null then
    raise exception 'invalid_request' using errcode = '22023';
  end if;

  -- One at a time per user, so a repeated request finds what the first created.
  perform pg_advisory_xact_lock(hashtext('start_more_less_game'), hashtext(v_user_id::text));
  select * into v_game
    from public.more_less_games where created_by = v_user_id and request_id = p_request_id;
  if found then
    return jsonb_build_object('status', 'created', 'game', public.more_less_game_to_json(v_game, v_user_id));
  end if;
  if public.app_setting('more_less_enabled') <> 1 then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  if cardinality(v_friends) = 0 and public.more_less_machine_left(v_user_id) = 0 then
    return jsonb_build_object('status', 'rejected', 'reason', 'too_many_games',
                              'limit', public.app_setting('more_less_machine_per_day'));
  end if;
  -- Always in the same order. A block at the same moment either comes first and ends the
  -- friendship, or waits and then deletes the game.
  foreach v_friend in array v_friends loop
    perform public.lock_user_pair(v_user_id, v_friend);
    v_reason := case
      when not public.setting_on_for('more_less_enabled', v_friend) or not exists (
        select 1 from public.friends f
         where f.status = 'accepted'
           and ((f.user_id = v_user_id and f.friend_id = v_friend)
             or (f.user_id = v_friend and f.friend_id = v_user_id))) then 'not_friends'
      when exists (
        select 1 from public.more_less_games g
          join public.more_less_players p on p.game_id = g.id and p.user_id = v_friend
         where g.created_by = v_user_id and g.closed_at is null and g.expires_at > now()
           and p.status = 'invited') then 'already_open'
      when (select count(*) from public.more_less_games g
              join public.more_less_players p on p.game_id = g.id and p.user_id = v_friend
             where g.created_by = v_user_id and p.status in ('declined', 'missed')
               and g.created_at > now() - interval '2 days'
               and public.game_day(g.created_at) = public.game_day(now()))
           >= public.app_setting('penalty_refusals_per_friend') then 'declined_today'
    end;
    if v_reason is not null then
      return jsonb_build_object('status', 'rejected', 'reason', v_reason, 'friend_id', v_friend);
    end if;
  end loop;

  insert into public.more_less_games (mode, created_by, request_id, league_id, status, expires_at)
  values (case when cardinality(v_friends) = 0 then 'machine' else 'friends' end,
          v_user_id, p_request_id, p_league_id, 'playing',
          now() + make_interval(hours => public.app_setting('more_less_answer_hours')))
  returning * into v_game;
  insert into public.more_less_players (game_id, seat, user_id, status, is_here)
  values (v_game.id, 1, v_user_id, 'joined', true);
  insert into public.more_less_players (game_id, seat, user_id, status, is_here)
  select v_game.id, f.n + 1, f.id, 'invited',
         public.is_player_here(f.id) and not exists (
           select 1 from public.more_less_players p
            where p.user_id = f.id and p.is_live and p.status = 'playing' and p.turn_ends_at > now())
    from unnest(v_friends) with ordinality as f(id, n);
  if v_game.mode = 'machine' then
    insert into public.more_less_players (game_id, seat, status) values (v_game.id, 2, 'joined');
  end if;
  if not public.draw_more_less_round(v_game.id, 1) or not public.draw_more_less_round(v_game.id, 2) then
    delete from public.more_less_games where id = v_game.id;
    return jsonb_build_object('status', 'rejected', 'reason', 'no_data');
  end if;

  if v_game.mode = 'machine' then
    update public.more_less_players set status = 'playing', party = 1 where game_id = v_game.id;
  else
    select bool_or(is_here) into v_has_lobby
      from public.more_less_players where game_id = v_game.id and seat > 1;
    if v_has_lobby then
      update public.more_less_games
         set status = 'lobby',
             lobby_ends_at = now() + make_interval(secs => public.app_setting('more_less_lobby_seconds'))
       where id = v_game.id;
      perform public.see_player(v_user_id);
    else
      perform public.begin_more_less_game(v_game.id);
    end if;
    perform public.add_more_less_event(
              p.user_id, case when p.is_here then 'invited_live' else 'invited' end, v_game.id)
       from public.more_less_players p where p.game_id = v_game.id and p.seat > 1;
  end if;
  select * into v_game from public.more_less_games where id = v_game.id;
  return jsonb_build_object('status', 'created', 'game', public.more_less_game_to_json(v_game, v_user_id));
end;
$$;

-- An invited friend accepts or declines; the creator starts without waiting any longer, or
-- calls it off, in the lobby. Returns {"status": "ok", "game"} or {"status": "rejected",
-- "reason"} with not_found or closed. Repeating it changes nothing.
create function public.answer_more_less_invitation(p_game_id uuid, p_accept boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_game public.more_less_games;
  v_me public.more_less_players;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_accept is null then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  if not exists (select 1 from public.more_less_players where game_id = p_game_id and user_id = v_user_id) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  v_game := public.update_more_less_game(p_game_id);
  select * into v_me from public.more_less_players where game_id = p_game_id and user_id = v_user_id;
  if v_game.closed_at is not null then
    return jsonb_build_object('status', 'rejected', 'reason', 'closed');
  end if;

  if v_me.seat = 1 and v_game.status = 'lobby' then
    if p_accept then
      perform public.begin_more_less_game(p_game_id);
    else
      update public.more_less_games
         set status = 'cancelled', closed_at = clock_timestamp(), lobby_ends_at = null where id = p_game_id;
      -- Not a refusal of theirs.
      delete from public.user_events
       where type = 'more_less' and payload ->> 'game_id' = p_game_id::text;
    end if;
  elsif v_me.status = 'invited' or v_me.status = 'joined' and v_me.seat > 1 and not p_accept then
    if not p_accept then
      update public.more_less_players set status = 'declined' where game_id = p_game_id and seat = v_me.seat;
    elsif v_game.status = 'lobby' then
      update public.more_less_players set status = 'joined' where game_id = p_game_id and seat = v_me.seat;
      perform public.see_player(v_user_id);
    else
      update public.more_less_players
         set status = 'playing',
             party = (select max(party) + 1 from public.more_less_players where game_id = p_game_id)
       where game_id = p_game_id and seat = v_me.seat;
    end if;
    if v_game.status = 'lobby' then
      if not exists (select 1 from public.more_less_players
                      where game_id = p_game_id and is_here and status = 'invited') then
        perform public.begin_more_less_game(p_game_id);
      end if;
    elsif not p_accept then
      perform public.finish_more_less(p_game_id);
    end if;
  end if;
  select * into v_game from public.more_less_games where id = p_game_id;
  return jsonb_build_object('status', 'ok', 'game', public.more_less_game_to_json(v_game, v_user_id));
end;
$$;

-- Whoever plays alone asks for the next question; its time starts now.
create function public.continue_more_less_game(p_game_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_game public.more_less_games;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not exists (select 1 from public.more_less_players where game_id = p_game_id and user_id = v_user_id) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  v_game := public.update_more_less_game(p_game_id);
  if v_game.status = 'playing' and v_game.mode = 'friends' then
    update public.more_less_players
       set turn_ends_at = clock_timestamp()
                          + make_interval(secs => public.app_setting('more_less_question_seconds'))
     where game_id = p_game_id and user_id = v_user_id and status = 'playing' and turn_ends_at is null;
  end if;
  return jsonb_build_object('status', 'ok', 'game', public.more_less_game_to_json(v_game, v_user_id));
end;
$$;

-- The answer of the caller to a question; the first one counts. A repeated or late call
-- changes nothing. Returns {"status": "ok", "game"} or {"status": "rejected", "reason"}
-- with not_found or closed.
create function public.answer_more_less_question(
  p_game_id uuid, p_turn integer, p_answer text, p_is_captain boolean default false
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_game public.more_less_games;
  v_me public.more_less_players;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_turn is null or p_is_captain is null or p_answer is null or p_answer not in ('more', 'less') then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  if not exists (select 1 from public.more_less_players where game_id = p_game_id and user_id = v_user_id) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  v_game := public.update_more_less_game(p_game_id);
  select * into v_me from public.more_less_players where game_id = p_game_id and user_id = v_user_id;
  if v_me.status = 'playing' and v_game.status = 'playing' and v_me.turn = p_turn
     and (v_game.mode = 'machine' or v_me.turn_ends_at is not null) then
    insert into public.more_less_answers (game_id, turn, seat, answer, is_captain)
    values (p_game_id, p_turn, v_me.seat, p_answer,
            -- Once a half, and not after a draw.
            p_is_captain and p_turn <= 10 and not exists (
              select 1 from public.more_less_answers a
               where a.game_id = p_game_id and a.seat = v_me.seat and a.is_captain
                 and (a.turn - 1) / 5 = (p_turn - 1) / 5))
    on conflict do nothing;
    perform public.resolve_more_less_turn(p_game_id, v_me.party);
    select * into v_game from public.more_less_games where id = p_game_id;
  elsif v_me.status not in ('playing', 'done') then
    return jsonb_build_object('status', 'rejected', 'reason', 'closed');
  end if;
  return jsonb_build_object('status', 'ok', 'game', public.more_less_game_to_json(v_game, v_user_id));
end;
$$;

-- The same as before, for either game that shows who is here.
create or replace function public.report_presence()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('penalty_duels_enabled') = 1 or public.app_setting('more_less_enabled') = 1 then
    perform public.see_player(auth.uid());
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Limits, TippDuck and push
-- ---------------------------------------------------------------------------

-- The same as before, with the larger limit of the members.
create or replace function public.app_setting(p_key text)
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_value integer;
  v_tester_mode boolean;
begin
  select s.value, s.tester_mode into v_value, v_tester_mode
    from public.app_settings s where s.key = p_key;
  if not found then
    raise exception 'unknown app setting: %', p_key using errcode = 'no_data_found';
  end if;
  if v_tester_mode and v_value = 2 then
    return case
      when auth.uid() is not null then public.is_tester(auth.uid())::integer
      when auth.role() = 'anon' then 0
      else 1
    end;
  end if;
  if p_key in ('machine_games_per_day', 'challenges_per_day', 'penalty_machine_per_day',
               'more_less_machine_per_day') and public.is_member(auth.uid()) then
    return greatest(v_value, public.app_setting('member_' || p_key));
  end if;
  return v_value;
end;
$$;

alter table public.shop_ledger drop constraint shop_ledger_type_sign;
alter table public.shop_ledger add constraint shop_ledger_type_sign check (
  case
    when type in ('challenge', 'team_match', 'machine', 'penalty', 'more_less') then amount > 0 and game_at is not null
    when type in ('purchase', 'rescue') then amount < 0 and game_at is null
    when type = 'adjustment' then amount <> 0 and game_at is null
    else false
  end);
-- The same as before, with one limit for every quick game.
create or replace function public.shop_limit_reached(
  p_user_id uuid, p_type text, p_at timestamptz, p_opponent_id uuid default null
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  with games as (
    select l.reference_id
      from public.shop_ledger l
      cross join lateral public.period_bounds('week', p_at) b
     where l.user_id = p_user_id
       -- The quick games share one limit.
       and (l.type = p_type or l.type in ('penalty', 'more_less') and p_type in ('penalty', 'more_less'))
       and l.game_at >= b.starts_at and l.game_at < b.ends_at
  )
  select case p_type
    when 'challenge' then
      (select count(*) from games) >= public.app_setting('shop_challenges_per_week')
      or (select count(*) from games g
            join public.challenge_participants p
              on p.challenge_id = g.reference_id::uuid and p.user_id = p_opponent_id)
         >= public.app_setting('shop_same_friend_per_week')
    when 'machine' then
      (select count(*) from games) >= public.app_setting('shop_machine_per_week')
    when 'penalty' then
      (select count(*) from games) >= public.app_setting('shop_penalties_per_week')
    when 'more_less' then
      (select count(*) from games) >= public.app_setting('shop_penalties_per_week')
    -- There is one a week.
    else false
  end;
$$;

-- The same as before, with the quiz.
create or replace function public.award_shop_points(p_user_id uuid default null)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_game record;
  v_points integer;
  v_count integer := 0;
begin
  if public.app_setting('shop_enabled') <> 1 then
    return 0;
  end if;

  for v_game in
    select g.*
      from (
        select p.user_id, 'challenge' as type, c.id::text as reference_id, c.closed_at as ended_at,
               coalesce(c.winner_side = p.side, false) as is_won, o.user_id as opponent_id
          from public.challenges c
          join public.challenge_participants p on p.challenge_id = c.id
          join public.challenge_participants o on o.challenge_id = c.id and o.side <> p.side
         where c.status = 'finished' and c.closed_at > now() - interval '2 days'
           -- Nothing was played when every match was void.
           and exists (select 1 from public.challenge_fixtures f
                        where f.challenge_id = c.id and f.result <> 'void')
        union all
        select e.user_id, 'team_match', m.round_id::text, m.finished_at,
               coalesce(m.winner_side = s.side, false), null
          from public.team_matches m
          join public.team_match_sides s on s.match_id = m.id
          join public.team_entries e on e.round_id = m.round_id and e.team_id = s.team_id
         where m.finished_at > now() - interval '2 days'
           and exists (select 1 from public.team_round_fixtures f
                        where f.round_id = m.round_id and f.result <> 'void')
        union all
        select e.user_id, 'machine', r.id::text, r.finished_at, coalesce(e.result = 'won', false), null
          from public.machine_rounds r
          join public.machine_entries e on e.round_id = r.id
         where r.finished_at > now() - interval '2 days'
           and exists (select 1 from public.machine_round_fixtures f
                        where f.round_id = r.id and f.result <> 'void')
        union all
        select s.user_id, 'penalty', d.id::text, d.closed_at, false, null
          from public.penalty_duels d
          cross join lateral (values (d.created_by), (d.opponent_id)) as s(user_id)
         where d.status = 'finished' and d.closed_at > now() - interval '2 days' and s.user_id is not null
        union all
        select p.user_id, 'more_less', g.id::text, g.closed_at, false, null
          from public.more_less_games g
          join public.more_less_players p on p.game_id = g.id and p.status = 'done'
         where g.status = 'finished' and g.closed_at > now() - interval '2 days' and p.user_id is not null
      ) g
     where (p_user_id is null or g.user_id = p_user_id)
       and public.setting_on_for('shop_enabled', g.user_id)
       and not exists (
         select 1 from public.shop_ledger l
          where l.user_id = g.user_id and l.type = g.type and l.reference_id = g.reference_id)
     -- Always in the same order, so that parallel runs cannot block each other.
     order by g.user_id, g.ended_at, g.reference_id
  loop
    -- A quick game only takes minutes, so a win is worth nothing more.
    v_points := case when v_game.type in ('penalty', 'more_less') then public.app_setting('shop_penalty_points')
                     else public.app_setting('shop_game_points')
                          + case when v_game.is_won then public.app_setting('shop_win_points') else 0 end end;
    continue when v_points = 0;
    perform public.lock_shop_points(v_game.user_id);
    continue when public.shop_limit_reached(
      v_game.user_id, v_game.type, v_game.ended_at, v_game.opponent_id);
    if public.post_shop_points(
         v_game.user_id, v_game.type, v_points, v_game.reference_id, v_game.ended_at) then
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end;
$$;

alter table public.push_queue
  drop constraint push_queue_kind_check,
  add constraint push_queue_kind_check check (kind in (
    'message', 'friend_request', 'challenge', 'team_invitation', 'team_message', 'ticket', 'reminder',
    'new_player', 'penalty', 'more_less'));

create function public.push_more_less()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.queue_push(new.user_id, 'more_less', new.id);
  return null;
end;
$$;

create trigger user_events_push_more_less
  after insert on public.user_events
  for each row when (new.type = 'more_less')
  execute function public.push_more_less();

-- The same as before, with the quiz.
create or replace function public.claim_pushes()
returns setof jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  return query
    with claimed as (
      delete from public.push_queue q
       where q.id in (select x.id from public.push_queue x order by x.id limit 200 for update skip locked)
      returning q.*
    ), news as (
      select c.id as queue_id, c.user_id, c.kind, m.sender_id::text as id, null::text as code, null::integer as xp,
             m.sender_id as actor_id, null::text as team_name
        from claimed c join public.messages m on m.id = c.ref_id
       where c.kind = 'message' and m.read_at is null
      union all
      select c.id, c.user_id, c.kind, null, null, null, f.user_id, null
        from claimed c join public.friends f on f.user_id = c.ref_id and f.friend_id = c.user_id
       where c.kind = 'friend_request' and f.status = 'pending'
      union all
      select c.id, c.user_id, c.kind, e.payload ->> 'challenge_id', e.code, e.amount, null, null
        from claimed c join public.user_events e on e.id = c.ref_id
       where c.kind = 'challenge' and e.read_at is null
      union all
      select c.id, c.user_id, c.kind, null, null, null, i.inviter_id, t.name
        from claimed c
        cross join lateral public.open_team_invitations(c.user_id) i
        join public.teams t on t.id = i.team_id
       where c.kind = 'team_invitation' and i.id = c.ref_id and public.app_setting('teams_enabled') = 1
      union all
      select c.id, c.user_id, c.kind, null, null, null, x.user_id, t.name
        from claimed c
        join public.team_messages x on x.id = c.ref_id and x.deleted_at is null
        join public.teams t on t.id = x.team_id
        join public.team_members me on me.team_id = x.team_id and me.user_id = c.user_id
                                   and me.left_at is null and me.chat_read_seq < x.seq
       where c.kind = 'team_message'
      union all
      select c.id, c.user_id, c.kind, null, null, null, null, null
        from claimed c join public.user_events e on e.id = c.ref_id
       where c.kind = 'ticket' and e.read_at is null
      union all
      select c.id, c.user_id, c.kind, null, r.code, null, null, null
        from claimed c
        cross join lateral (select public.due_reminder(c.user_id) as code) r
       where c.kind = 'reminder' and r.code is not null
      union all
      select c.id, c.user_id, c.kind, null, null, null, (e.payload ->> 'user_id')::uuid, null
        from claimed c join public.user_events e on e.id = c.ref_id
       where c.kind = 'new_player' and e.read_at is null
      union all
      select c.id, c.user_id, c.kind, d.id::text, e.code, e.amount,
             case when d.created_by = c.user_id then d.opponent_id else d.created_by end, null
        from claimed c
        join public.user_events e on e.id = c.ref_id
        join public.penalty_duels d on d.id = (e.payload ->> 'duel_id')::uuid
       where c.kind = 'penalty' and e.read_at is null
      union all
      -- About somebody who invited; the result of a company is about nobody.
      select c.id, c.user_id, c.kind, g.id::text, e.code, e.amount,
             case when e.code in ('invited', 'invited_live') then g.created_by else (
               select min(p.user_id::text)::uuid from public.more_less_players p
                where p.game_id = g.id and p.user_id <> c.user_id having count(*) = 1) end, null
        from claimed c
        join public.user_events e on e.id = c.ref_id
        join public.more_less_games g on g.id = (e.payload ->> 'game_id')::uuid
       where c.kind = 'more_less' and e.read_at is null
    )
    select jsonb_build_object(
             'kind', n.kind,
             'id', n.id,
             'code', n.code,
             'xp', n.xp,
             'nickname', p.nickname,
             'team_name', n.team_name,
             'subscriptions', s.list)
      from news n
      left join public.profiles p on p.id = n.actor_id
      cross join lateral (
        select jsonb_agg(jsonb_build_object(
                 'endpoint', s.endpoint, 'p256dh', s.p256dh, 'auth', s.auth, 'locale', s.locale)) as list
          from public.push_subscriptions s where s.user_id = n.user_id) s
     where s.list is not null and public.app_setting('push_enabled') = 1
     order by n.queue_id;
end;
$$;

-- The same as before, with every quick game of the week.
create or replace function public.get_shop()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_me public.team_members;
  v_season record;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not public.setting_on_for('shop_enabled', v_user_id) then
    return null;
  end if;
  perform public.award_shop_points(v_user_id);
  v_me := public.shop_team(v_user_id);
  select * into v_season from public.shop_season_days(now()) d where d.is_running
   order by d.starts_on desc, d.code limit 1;
  return jsonb_build_object(
    'balance', public.shop_balance(v_user_id),
    'game_points', public.app_setting('shop_game_points'),
    'win_points', public.app_setting('shop_win_points'),
    'week', (
      select jsonb_build_object(
               'challenges', count(*) filter (where l.type = 'challenge'),
               'max_challenges', public.app_setting('shop_challenges_per_week'),
               'max_same_friend', public.app_setting('shop_same_friend_per_week'),
               'machine', count(*) filter (where l.type = 'machine'),
               'max_machine', public.app_setting('shop_machine_per_week'),
               'penalties', count(*) filter (where l.type in ('penalty', 'more_less')),
               -- Null for who cannot play them.
               'max_penalties', case when public.app_setting('penalty_duels_enabled') = 1
                                           or public.app_setting('more_less_enabled') = 1
                 then public.app_setting('shop_penalties_per_week') end)
        from public.period_bounds('week', now()) b
        left join public.shop_ledger l
          on l.user_id = v_user_id and l.game_at >= b.starts_at and l.game_at < b.ends_at),
    'season', case when v_season.code is not null then
      jsonb_build_object('code', v_season.code, 'ends_on', v_season.ends_on) end,
    'next_season', (
      select jsonb_build_object('code', d.code, 'starts_on', d.starts_on)
        from public.shop_season_days(now()) d
       where not d.is_running order by d.starts_on, d.code limit 1),
    'items', (
      select coalesce(jsonb_agg(
               jsonb_build_object(
                 'code', i.code,
                 'kind', i.kind,
                 'price', i.price,
                 'season', i.season,
                 'is_new', coalesce(i.new_until >= (now() at time zone 'Europe/Budapest')::date, false),
                 'is_sold', i.is_enabled and (i.season is null or i.season is not distinct from v_season.code),
                 'is_owned', u.item_code is not null or o.item_code is not null,
                 'is_used', coalesce(i.code in (s.celebration, s.challenge_card, s.shirt, s.hat, t.crest), false),
                 -- Only the captain changes what the team shows.
                 'can_use', i.kind <> 'emoji' and (i.kind <> 'team_crest' or v_me.is_captain))
               order by i.sort_order, i.code), '[]'::jsonb)
        from public.shop_items i
        left join public.user_items u on u.user_id = v_user_id and u.item_code = i.code
        left join public.shop_looks s on s.user_id = v_user_id
        left join public.teams t on t.id = v_me.team_id
        left join public.team_items o on o.team_id = v_me.team_id and o.item_code = i.code
       -- Something taken out of the shop, or out of season, stays with those who have it.
       where ((i.is_enabled and (i.season is null or i.season is not distinct from v_season.code))
              or u.item_code is not null or o.item_code is not null)
         and (i.kind <> 'team_crest' or v_me.team_id is not null)
         and (i.kind <> 'shirt' or public.setting_on_for('own_shirt_enabled', v_user_id))));
end;
$$;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------

revoke all on function
  public.claim_previous_tables_due(),
  public.add_more_less_event(uuid, text, uuid, integer),
  public.delete_more_less_events(),
  public.delete_more_less_invitation(),
  public.delete_lonely_more_less_game(),
  public.delete_open_more_less_of_blocked(),
  public.more_less_topics(),
  public.more_less_table(integer, boolean),
  public.more_less_values(integer, boolean, text),
  public.more_less_pair(jsonb, jsonb),
  public.more_less_chain(jsonb, text[]),
  public.draw_more_less_round(uuid, integer),
  public.more_less_right_answer(uuid, integer),
  public.finish_more_less(uuid, integer),
  public.resolve_more_less_turn(uuid, integer, boolean),
  public.begin_more_less_game(uuid),
  public.update_more_less_game(uuid),
  public.close_more_less_games(),
  public.more_less_game_to_json(public.more_less_games, uuid),
  public.more_less_machine_left(uuid),
  public.push_more_less(),
  public.get_more_less_games(),
  public.get_more_less_game(uuid),
  public.get_more_less_options(),
  public.start_more_less_game(uuid, uuid[], integer),
  public.answer_more_less_invitation(uuid, boolean),
  public.continue_more_less_game(uuid),
  public.answer_more_less_question(uuid, integer, text, boolean)
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_more_less_games(),
  public.get_more_less_game(uuid),
  public.get_more_less_options(),
  public.start_more_less_game(uuid, uuid[], integer),
  public.answer_more_less_invitation(uuid, boolean),
  public.continue_more_less_game(uuid),
  public.answer_more_less_question(uuid, integer, text, boolean)
  to authenticated;
grant execute on function public.claim_previous_tables_due() to service_role;

select cron.schedule('close-more-less-games', '* * * * *', 'select public.close_more_less_games()');
