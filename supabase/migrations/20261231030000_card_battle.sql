-- "Focikártya-csata" (football cards): a quick game for two, against a friend or the
-- machine. Both get five clubs of one league as cards. In each round one of them lays a card
-- and says what counts, the other answers with a card, and the stronger one takes the round.
-- Contract is verified by supabase/sql_checks/card_battle_checks.sql.
-- See docs/core_logic/card_battle.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('card_battle_enabled', 0, 0, 2,
   'Focikártya-csata (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);
insert into public.app_settings (key, value, min_value, max_value, description) values
  ('card_battle_machine_per_day', 3, 0, 1000, 'Focikártya-csata: ennyit játszhat egy játékos egy nap a gép ellen'),
  ('member_card_battle_machine_per_day', 10, 0, 1000, 'Focikártya-csata: ennyit játszhat egy klubtag egy nap a gép ellen'),
  ('card_battle_answer_hours', 24, 1, 168, 'Focikártya-csata: ennyi óra van egy lépésre, ha nincs itt mindkét játékos'),
  ('card_battle_invite_seconds', 120, 30, 600, 'Focikártya-csata: legfeljebb ennyi másodpercig várunk az itt lévő barátra'),
  ('card_battle_turn_seconds', 15, 5, 60, 'Focikártya-csata: élőben ennyi másodperc van egy lépésre');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.card_battles (
  id uuid primary key default gen_random_uuid(),
  mode text not null check (mode in ('machine', 'friend')),
  -- Side 1.
  created_by uuid not null references public.profiles (id) on delete cascade,
  request_id uuid not null,
  -- Side 2. Null for the machine.
  opponent_id uuid references public.profiles (id) on delete cascade,
  -- invited: the creator waits for a friend who is here. expired: without a result.
  status text not null
    check (status in ('invited', 'playing', 'finished', 'declined', 'cancelled', 'expired')),
  -- Both are here, and a step takes seconds. Otherwise they have a day for each.
  is_live boolean not null default false,
  -- When side 2 accepted it.
  joined_at timestamptz,
  league_id integer not null,
  league_name text not null,
  -- Whether the numbers are of the season before.
  is_previous boolean not null,
  -- Who begins, and by turns after that.
  first_side smallint not null check (first_side in (1, 2)),
  -- What counts in the last round. Both know it from the start.
  final_topic text not null check (final_topic in ('goals', 'form', 'place')),
  round smallint not null default 1 check (round between 1 and 5),
  -- What the round is worth; more after a draw.
  value smallint not null default 1,
  points_1 smallint not null default 0,
  points_2 smallint not null default 0,
  -- Whose step it is, and until when.
  turn_side smallint check (turn_side in (1, 2)),
  turn_ends_at timestamptz,
  -- Steps in a row that the time made for them.
  missed_1 smallint not null default 0,
  missed_2 smallint not null default 0,
  created_at timestamptz not null default now(),
  closed_at timestamptz,
  winner_side smallint check (winner_side in (1, 2)),
  -- Whoever did not step in a day has lost.
  is_timed_out boolean not null default false,
  xp_1 integer not null default 0,
  xp_2 integer not null default 0,
  unique (created_by, request_id),
  check ((mode = 'machine') = (opponent_id is null)),
  check (opponent_id <> created_by),
  check ((closed_at is null) = (status in ('invited', 'playing'))),
  check ((turn_ends_at is null) = (closed_at is not null)),
  check ((winner_side is not null) = (status = 'finished'))
);
create index card_battles_creator_idx on public.card_battles (created_by, created_at desc);
create index card_battles_opponent_idx on public.card_battles (opponent_id, created_at desc);
create index card_battles_open_idx on public.card_battles (turn_ends_at) where closed_at is null;
create index card_battles_closed_idx on public.card_battles (closed_at) where status = 'finished';

create table public.card_battle_cards (
  battle_id uuid not null references public.card_battles (id) on delete cascade,
  side smallint not null check (side in (1, 2)),
  number smallint not null check (number between 1 and 5),
  club_id bigint not null,
  club text not null,
  goals integer not null,
  -- The last five matches, such as WWDLW; null for the season before.
  results text,
  -- Points from those, or the wins of the season before.
  form integer not null,
  place integer not null,
  -- Among the clubs of the league, 0 is the weakest and 1 the strongest. For the machine.
  goals_rank double precision not null,
  form_rank double precision not null,
  place_rank double precision not null,
  -- In which round it was laid.
  round smallint check (round between 1 and 5),
  primary key (battle_id, side, number),
  unique (battle_id, side, round)
);

create table public.card_battle_rounds (
  battle_id uuid not null references public.card_battles (id) on delete cascade,
  round smallint not null check (round between 1 and 5),
  topic text not null check (topic in ('goals', 'form', 'place')),
  -- Who said the topic. Null in the last round.
  caller smallint check (caller in (1, 2)),
  value smallint not null,
  -- Null for a draw.
  winner_side smallint check (winner_side in (1, 2)),
  resolved_at timestamptz,
  primary key (battle_id, round),
  -- Nobody says the same twice.
  unique (battle_id, caller, topic)
);

alter table public.card_battles enable row level security;
alter table public.card_battle_cards enable row level security;
alter table public.card_battle_rounds enable row level security;
revoke all on table public.card_battles, public.card_battle_cards, public.card_battle_rounds
  from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------

create index user_events_card_battle_idx
  on public.user_events ((payload ->> 'battle_id')) where type = 'card_battle';

create function public.add_card_battle_event(p_user_id uuid, p_code text, p_battle_id uuid, p_xp integer default null)
returns void
language sql
security definer
set search_path = ''
as $$
  -- Only the last one of them says something.
  delete from public.user_events
   where user_id = p_user_id and type = 'card_battle' and payload ->> 'battle_id' = p_battle_id::text
     and code in ('invited', 'invited_live', 'your_turn');
  insert into public.user_events (user_id, type, code, amount, payload)
  values (p_user_id, 'card_battle', p_code, nullif(p_xp, 0), jsonb_build_object('battle_id', p_battle_id));
$$;

create function public.delete_card_battle_events()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.user_events where type = 'card_battle' and payload ->> 'battle_id' = old.id::text;
  return null;
end;
$$;
create trigger card_battles_delete_events
  after delete on public.card_battles
  for each row execute function public.delete_card_battle_events();

-- An invitation that nobody can accept any more is not news.
create function public.delete_card_battle_invitation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.user_events
   where type = 'card_battle' and payload ->> 'battle_id' = new.id::text
     and code in ('invited', 'invited_live', 'your_turn');
  return null;
end;
$$;
create trigger card_battles_delete_invitation
  after update of status on public.card_battles
  for each row when (new.status in ('finished', 'declined', 'cancelled', 'expired'))
  execute function public.delete_card_battle_invitation();

create function public.delete_open_card_battles_of_blocked()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.card_battles b
   where b.closed_at is null
     and ((b.created_by = new.blocker_id and b.opponent_id = new.blocked_id)
       or (b.created_by = new.blocked_id and b.opponent_id = new.blocker_id));
  return null;
end;
$$;
create trigger blocks_delete_open_card_battles
  after insert on public.blocks
  for each row execute function public.delete_open_card_battles_of_blocked();

-- ---------------------------------------------------------------------------
-- The cards
-- ---------------------------------------------------------------------------

-- The clubs of a league that can be cards; none when there are fewer than ten, or when the
-- league has more than one table. Uses the same tables as "Több vagy kevesebb?".
create function public.card_battle_clubs(p_league_id integer, p_is_previous boolean)
returns table (club_id bigint, club text, goals integer, results text, form integer, place integer,
               goals_rank double precision, form_rank double precision, place_rank double precision)
language sql
stable
security definer
set search_path = ''
as $$
  with listed as (
    -- Some leagues list a club twice, for the first phase and for the second.
    select distinct on (id) (s ->> 'club_id')::bigint as id, s ->> 'club' as name,
           (s ->> 'played')::integer as played, (s ->> 'goals_for')::integer as goals,
           (s ->> 'won')::integer as won, (s ->> 'rank')::integer as place,
           case when not p_is_previous and s ->> 'form' ~ '^[WDL]{5,}$' then right(s ->> 'form', 5) end as results
      from public.more_less_table(p_league_id, p_is_previous) t
      cross join lateral jsonb_array_elements(t.standings) s
     order by id, played desc
  ), clubs as (
    select l.*,
           case when p_is_previous then l.won
                else 3 * (length(l.results) - length(replace(l.results, 'W', '')))
                     + length(l.results) - length(replace(l.results, 'D', '')) end as form
      from listed l
     -- Whoever has played much less is not a fair card.
     where l.played >= (select percentile_disc(0.5) within group (order by played) from listed) - 2
       and l.goals is not null and l.place is not null
  ), good as (
    select * from clubs where form is not null
  )
  select g.id, g.name, g.goals, g.results, g.form, g.place,
         percent_rank() over (order by g.goals), percent_rank() over (order by g.form),
         percent_rank() over (order by g.place desc)
    from good g
   where (select count(*) >= 10 and count(distinct place) = count(*) from good);
$$;

-- Ten clubs, neighbours in the table in pairs, and each side gets one of every pair.
create function public.deal_card_battle(p_battle_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  with drawn as (
    select c.* from public.card_battles b
      cross join lateral public.card_battle_clubs(b.league_id, b.is_previous) c
     where b.id = p_battle_id order by random() limit 10
  ), paired as (
    select d.*, (row_number() over (order by d.place) + 1) / 2 as pair from drawn d
  ), dealt as (
    select p.*, row_number() over (partition by p.pair order by random()) as side from paired p
  )
  insert into public.card_battle_cards (battle_id, side, number, club_id, club, goals, results, form, place,
                                        goals_rank, form_rank, place_rank)
  select p_battle_id, d.side, d.pair, d.club_id, d.club, d.goals, d.results, d.form, d.place,
         d.goals_rank, d.form_rank, d.place_rank
    from dealt d;
$$;

-- ---------------------------------------------------------------------------
-- The game
-- ---------------------------------------------------------------------------

create function public.card_battle_player(p_battle public.card_battles, p_side integer)
returns uuid
language sql
immutable
set search_path = ''
as $$
  select case p_side when 1 then p_battle.created_by else p_battle.opponent_id end;
$$;

-- Who says the topic: by turns, and nobody in the last round.
create function public.card_battle_caller(p_battle public.card_battles)
returns integer
language sql
immutable
set search_path = ''
as $$
  select case when p_battle.round < 5 then 1 + (p_battle.first_side + p_battle.round) % 2 end;
$$;

-- Closes it with a winner. p_actor has just seen it.
create function public.finish_card_battle(
  p_battle_id uuid, p_winner integer, p_actor integer default null, p_is_timed_out boolean default false
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_battle public.card_battles;
  v_user_id uuid;
  v_xp integer := 0;
begin
  update public.card_battles
     set status = 'finished', winner_side = p_winner, is_timed_out = p_is_timed_out,
         closed_at = clock_timestamp(), turn_side = null, turn_ends_at = null
   where id = p_battle_id
  returning * into v_battle;
  v_user_id := public.card_battle_player(v_battle, p_winner);
  -- Shared with the other quick games: the first win of the day in any of them.
  if v_user_id is not null and public.app_setting('penalty_first_win_xp') > 0 then
    insert into public.xp_ledger (user_id, source, reference_id, amount)
    values (v_user_id, 'penalty', 'first_win:' || public.game_day(now()),
            public.app_setting('penalty_first_win_xp'))
    on conflict do nothing
    returning amount into v_xp;
    v_xp := coalesce(v_xp, 0);
    update public.card_battles
       set xp_1 = case when p_winner = 1 then v_xp else 0 end,
           xp_2 = case when p_winner = 2 then v_xp else 0 end
     where id = p_battle_id;
  end if;
  for v_side in 1..2 loop
    v_user_id := public.card_battle_player(v_battle, v_side);
    if v_battle.mode = 'friend' and v_side is distinct from p_actor then
      perform public.add_card_battle_event(
        v_user_id, case when v_side = p_winner then 'won' else 'lost' end, p_battle_id,
        case when v_side = p_winner then v_xp end);
    end if;
  end loop;
end;
$$;

-- Counts a round in which both have laid a card.
create function public.resolve_card_battle_round(p_battle_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_battle public.card_battles;
  v_topic text;
  v_diff integer;
  v_places integer;
  v_winner integer;
begin
  select * into v_battle from public.card_battles where id = p_battle_id;
  select topic into v_topic from public.card_battle_rounds
   where battle_id = p_battle_id and round = v_battle.round;
  select case v_topic when 'goals' then a.goals - b.goals when 'form' then a.form - b.form
                      else b.place - a.place end, b.place - a.place
    into strict v_diff, v_places
    from public.card_battle_cards a
    join public.card_battle_cards b on b.battle_id = a.battle_id and b.side = 2 and b.round = a.round
   where a.battle_id = p_battle_id and a.side = 1 and a.round = v_battle.round;
  if v_diff = 0 and v_battle.round = 5 then
    v_diff := v_places;
  end if;
  v_winner := case when v_diff > 0 then 1 when v_diff < 0 then 2 end;
  update public.card_battle_rounds
     set winner_side = v_winner, resolved_at = clock_timestamp()
   where battle_id = p_battle_id and round = v_battle.round;
  update public.card_battles
     set points_1 = least(3, points_1 + case when v_winner = 1 then value else 0 end),
         points_2 = least(3, points_2 + case when v_winner = 2 then value else 0 end),
         value = case when v_winner is null then value + 1 else 1 end,
         round = least(5, round + 1)
   where id = p_battle_id;
end;
$$;

-- Lays a card for a side whose step it is, and gives the step to who comes next. A topic
-- only for who says it. The caller holds the row of the battle and has checked the card.
create function public.lay_battle_card(
  p_battle_id uuid, p_side integer, p_number integer, p_topic text default null, p_is_player boolean default true
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- For the cards to turn on the screen, before the time of the next step starts.
  c_pause constant interval := interval '6 seconds';
  -- Whoever left is not waited for.
  c_missed constant integer := 2;
  v_battle public.card_battles;
  v_is_answer boolean;
  v_next integer;
  v_user_id uuid;
begin
  select * into v_battle from public.card_battles where id = p_battle_id;
  v_is_answer := p_topic is null;
  update public.card_battle_cards
     set round = v_battle.round where battle_id = p_battle_id and side = p_side and number = p_number;
  if v_is_answer then
    perform public.resolve_card_battle_round(p_battle_id);
    select * into v_battle from public.card_battles where id = p_battle_id;
    if v_battle.round = 5 and greatest(v_battle.points_1, v_battle.points_2) < 3 then
      -- Both have one card left, so nobody has anything to choose.
      insert into public.card_battle_rounds (battle_id, round, topic, value)
      values (p_battle_id, 5, v_battle.final_topic, v_battle.value);
      update public.card_battle_cards set round = 5 where battle_id = p_battle_id and round is null;
      perform public.resolve_card_battle_round(p_battle_id);
      select * into v_battle from public.card_battles where id = p_battle_id;
    end if;
    if greatest(v_battle.points_1, v_battle.points_2) >= 3 then
      perform public.finish_card_battle(p_battle_id, case when v_battle.points_1 >= 3 then 1 else 2 end,
                                        case when p_is_player and not v_battle.is_live then p_side end);
      if v_battle.is_live then
        -- Whoever is still there has seen it.
        delete from public.user_events
         where type = 'card_battle' and payload ->> 'battle_id' = p_battle_id::text
           and (v_battle.missed_1 = 0 and user_id = v_battle.created_by
                or v_battle.missed_2 = 0 and user_id = v_battle.opponent_id);
      end if;
      return;
    end if;
    v_next := public.card_battle_caller(v_battle);
  else
    insert into public.card_battle_rounds (battle_id, round, topic, caller, value)
    values (p_battle_id, v_battle.round, p_topic, p_side, v_battle.value);
    v_next := 3 - p_side;
  end if;

  update public.card_battles
     set turn_side = v_next,
         missed_1 = case when p_side = 1 then case when p_is_player then 0 else missed_1 + 1 end else missed_1 end,
         missed_2 = case when p_side = 2 then case when p_is_player then 0 else missed_2 + 1 end else missed_2 end
   where id = p_battle_id
  returning * into v_battle;
  update public.card_battles
     set turn_ends_at = clock_timestamp() + case
           when not is_live then make_interval(hours => public.app_setting('card_battle_answer_hours'))
           else case when v_is_answer then c_pause else interval '1 second' end
                + case when case v_next when 1 then missed_1 else missed_2 end >= c_missed then interval '3 seconds'
                       else make_interval(secs => public.app_setting('card_battle_turn_seconds')) end end
   where id = p_battle_id;
  v_user_id := public.card_battle_player(v_battle, v_next);
  if v_battle.mode = 'friend' and not v_battle.is_live and v_next <> p_side then
    perform public.add_card_battle_event(
      v_user_id, case when v_next = 2 and v_battle.joined_at is null then 'invited' else 'your_turn' end, p_battle_id);
  end if;
end;
$$;

-- The steps of the machine, which knows its own cards and what counts, and is sometimes
-- careless.
create function public.play_card_battle_machine(p_battle_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_battle public.card_battles;
  v_topic text;
  v_number integer;
  v_choice text;
begin
  loop
    select * into v_battle from public.card_battles where id = p_battle_id;
    exit when v_battle.status <> 'playing' or v_battle.turn_side <> 2;
    select r.topic into v_topic from public.card_battle_rounds r
     where r.battle_id = p_battle_id and r.round = v_battle.round;
    if v_topic is null then
      -- A card that is good in this, but not in the rest, and not needed at the end.
      select c.number, t.topic into v_number, v_choice
        from public.card_battle_cards c
        cross join lateral (values ('goals', c.goals_rank), ('form', c.form_rank), ('place', c.place_rank)) as t(topic, rank)
       where c.battle_id = p_battle_id and c.side = 2 and c.round is null
         and not exists (select 1 from public.card_battle_rounds r
                          where r.battle_id = p_battle_id and r.caller = 2 and r.topic = t.topic)
       order by 3.4 * t.rank - 0.75 * (c.goals_rank + c.form_rank + c.place_rank)
                - case when case v_battle.final_topic when 'goals' then c.goals_rank when 'form' then c.form_rank
                            else c.place_rank end > 0.8 then 0.3 else 0 end
                + 0.9 * random() desc
       limit 1;
      perform public.lay_battle_card(p_battle_id, 2, v_number, v_choice);
    else
      with hand as (
        select c.number, c.goals_rank + c.form_rank + c.place_rank as total,
               case v_topic when 'goals' then c.goals_rank when 'form' then c.form_rank else c.place_rank end as rank
          from public.card_battle_cards c
         where c.battle_id = p_battle_id and c.side = 2 and c.round is null
      ), mood as materialized (
        select random() < 0.18 as is_careless, (select max(rank) from hand) as best
      )
      select h.number into v_number
        from hand h cross join mood m
       order by case when m.is_careless then random()
                     -- Loses with the worst card, or wins with the smallest that is enough.
                     when m.best < 0.53 then h.total
                     when h.rank > 0.7 then h.rank
                     else 2 - h.rank end
       limit 1;
      perform public.lay_battle_card(p_battle_id, 2, v_number);
    end if;
  end loop;
end;
$$;

-- Both play from now on; live when both are here.
create function public.begin_card_battle(p_battle_id uuid, p_is_live boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_battle public.card_battles;
begin
  update public.card_battles
     set status = 'playing', is_live = p_is_live, turn_side = first_side,
         turn_ends_at = clock_timestamp() + case
           when p_is_live then interval '4 seconds' + make_interval(secs => public.app_setting('card_battle_turn_seconds'))
           else make_interval(hours => public.app_setting('card_battle_answer_hours')) end
   where id = p_battle_id
  returning * into v_battle;
  if v_battle.mode = 'machine' then
    perform public.play_card_battle_machine(p_battle_id);
  elsif not p_is_live then
    -- A friend hears of it when there is something to do.
    delete from public.user_events
     where type = 'card_battle' and payload ->> 'battle_id' = p_battle_id::text and code = 'invited_live';
    if v_battle.turn_side = 2 then
      perform public.add_card_battle_event(v_battle.opponent_id, 'invited', p_battle_id);
    end if;
  end if;
end;
$$;

-- What the time decides about one battle. Returns it as it is then, locked.
create function public.update_card_battle(p_battle_id uuid)
returns public.card_battles
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- A step sent in the last moment still arrives.
  c_grace constant interval := interval '1 second';
  -- While somebody is there, their app asks every second.
  c_left_alone constant interval := interval '1 minute';
  v_battle public.card_battles;
  v_number integer;
  v_topic text;
begin
  select * into v_battle from public.card_battles where id = p_battle_id for update;
  if not found or v_battle.closed_at is not null
     or clock_timestamp() < v_battle.turn_ends_at
        + (case when v_battle.is_live then c_grace else interval '0' end) then
    return v_battle;
  end if;

  if v_battle.status = 'invited' then
    if exists (select 1 from public.player_presence
                where user_id = v_battle.created_by and seen_at > clock_timestamp() - interval '15 seconds') then
      perform public.begin_card_battle(p_battle_id, false);
    else
      update public.card_battles
         set status = 'cancelled', closed_at = clock_timestamp(), turn_ends_at = null where id = p_battle_id;
    end if;
  elsif v_battle.is_live then
    if v_battle.turn_ends_at + c_left_alone < clock_timestamp() then
      -- Everybody left: they can go on later.
      update public.card_battles
         set is_live = false,
             turn_ends_at = clock_timestamp() + make_interval(hours => public.app_setting('card_battle_answer_hours'))
       where id = p_battle_id;
      perform public.add_card_battle_event(
        public.card_battle_player(v_battle, v_battle.turn_side), 'your_turn', p_battle_id);
    else
      select c.number into v_number from public.card_battle_cards c
       where c.battle_id = p_battle_id and c.side = v_battle.turn_side and c.round is null
       order by random() limit 1;
      if v_battle.turn_side = public.card_battle_caller(v_battle) then
        select t.topic into v_topic from unnest(array['goals', 'form', 'place']) as t(topic)
         where not exists (select 1 from public.card_battle_rounds r
                            where r.battle_id = p_battle_id and r.caller = v_battle.turn_side and r.topic = t.topic)
         order by random() limit 1;
      end if;
      perform public.lay_battle_card(p_battle_id, v_battle.turn_side, v_number, v_topic, false);
    end if;
  elsif v_battle.mode = 'friend' and v_battle.joined_at is not null then
    perform public.finish_card_battle(p_battle_id, 3 - v_battle.turn_side, null, true);
  else
    -- The machine does not mind, and a friend who never came has not lost.
    update public.card_battles
       set status = 'expired', closed_at = clock_timestamp(), turn_side = null, turn_ends_at = null
     where id = p_battle_id;
    if v_battle.mode = 'friend' and v_battle.turn_side = 2 then
      perform public.add_card_battle_event(v_battle.created_by, 'expired', p_battle_id);
    end if;
  end if;
  select * into v_battle from public.card_battles where id = p_battle_id;
  return v_battle;
end;
$$;

-- Every minute: the battles nobody looks at.
create function public.close_card_battles()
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
    select b.id from public.card_battles b
     where b.closed_at is null
       and b.turn_ends_at + case when b.is_live then interval '1 minute' else interval '0' end < now()
     order by b.id
  loop
    begin
      perform public.update_card_battle(v_id);
      v_count := v_count + 1;
    exception when others then
      raise warning 'card battle % was not closed: % (%)', v_id, sqlerrm, sqlstate;
    end;
  end loop;
  return v_count;
end;
$$;

-- ---------------------------------------------------------------------------
-- Reading
-- ---------------------------------------------------------------------------

create function public.battle_card_to_json(p_card public.card_battle_cards)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select jsonb_build_object('number', p_card.number, 'club', p_card.club, 'goals', p_card.goals,
                            'results', p_card.results, 'form', p_card.form, 'place', p_card.place,
                            'round', p_card.round);
$$;

-- A battle from the view of one of its players. A card of the other one is told only when
-- its round is counted, and the own cards only after accepting. Null for a player who
-- blocked the other, or was blocked.
create function public.card_battle_to_json(p_battle public.card_battles, p_viewer uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', p_battle.id,
    'mode', p_battle.mode,
    'status', p_battle.status,
    'is_creator', me.side = 1,
    'has_joined', p_battle.mode = 'machine' or p_battle.joined_at is not null,
    'is_live', p_battle.is_live,
    'is_previous', p_battle.is_previous,
    'league', p_battle.league_name,
    'created_at', p_battle.created_at,
    'expires_at', p_battle.turn_ends_at,
    'closed_at', p_battle.closed_at,
    'opponent', case when p_battle.mode = 'friend' then
      jsonb_build_object('id', o.id, 'nickname', o.nickname, 'avatar_key', o.avatar_key) end,
    'result', case when p_battle.status = 'finished' then
      case when p_battle.winner_side = me.side then 'won' else 'lost' end end,
    'is_timed_out', p_battle.is_timed_out,
    'xp', case me.side when 1 then p_battle.xp_1 else p_battle.xp_2 end,
    'next_win_xp', public.next_penalty_win_xp(p_viewer),
    'final_topic', p_battle.final_topic,
    'cards', case when v.is_in then (
      select jsonb_agg(public.battle_card_to_json(c) order by c.number)
        from public.card_battle_cards c where c.battle_id = p_battle.id and c.side = me.side)
      else '[]'::jsonb end,
    'rounds', case when v.is_in then (
      select coalesce(jsonb_agg(jsonb_build_object(
               'round', r.round, 'topic', r.topic, 'is_mine', r.caller is not distinct from me.side,
               'value', r.value, 'is_over', r.resolved_at is not null,
               'winner', case when r.winner_side = me.side then 'me' when r.winner_side is not null then 'other' end,
               'other_card', case when r.resolved_at is not null then (
                 select public.battle_card_to_json(c) from public.card_battle_cards c
                  where c.battle_id = p_battle.id and c.side <> me.side and c.round = r.round) end)
               order by r.round), '[]'::jsonb)
        from public.card_battle_rounds r where r.battle_id = p_battle.id)
      else '[]'::jsonb end,
    'turn', case when p_battle.status = 'playing' then jsonb_build_object(
      'round', p_battle.round,
      'value', p_battle.value,
      'is_mine', p_battle.turn_side = me.side,
      -- Not the time itself: the clock of a phone may be wrong.
      'ms_left', case when p_battle.is_live then
        greatest(0, (extract(epoch from p_battle.turn_ends_at - clock_timestamp()) * 1000)::integer) end) end)
    from (select case when p_battle.created_by = p_viewer then 1 else 2 end as side) me
    cross join lateral (select me.side = 1 or p_battle.joined_at is not null as is_in) v
    left join public.public_profiles o
      on o.id = case me.side when 1 then p_battle.opponent_id else p_battle.created_by end
   where p_viewer in (p_battle.created_by, p_battle.opponent_id)
     and (p_battle.mode = 'machine' or o.id is not null);
$$;

create function public.card_battle_machine_left(p_user_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(0, public.app_setting('card_battle_machine_per_day') - count(*))::integer
    from public.card_battles b
   where b.created_by = p_user_id and b.mode = 'machine'
     and b.created_at > now() - interval '2 days'
     and public.game_day(b.created_at) = public.game_day(now());
$$;

-- The caller's battles: the open ones and those that ended in the last two days.
create function public.get_card_battles()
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
  if public.app_setting('card_battle_enabled') <> 1 then
    return '[]'::jsonb;
  end if;
  for v_id in
    select b.id from public.card_battles b
     where v_user_id in (b.created_by, b.opponent_id) and b.closed_at is null
       and not b.is_live and b.turn_ends_at <= now()
     order by b.id
  loop
    perform public.update_card_battle(v_id);
  end loop;
  return coalesce((
    select jsonb_agg(x.battle order by x.created_at desc)
      from (select b.created_at, public.card_battle_to_json(b, v_user_id) as battle
              from public.card_battles b
             where v_user_id in (b.created_by, b.opponent_id)
               and (b.closed_at is null
                    or b.status = 'finished' and b.closed_at > now() - interval '2 days')
               -- Not before the one who invited has laid a card.
               and (b.created_by = v_user_id or b.joined_at is not null
                    or b.status = 'invited' or b.turn_side = 2)
             order by b.closed_at desc nulls first, b.created_at desc
             limit 50) x
     where x.battle is not null), '[]'::jsonb);
end;
$$;

-- One battle, or null. The app asks for a live one every second.
create function public.get_card_battle(p_battle_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_battle public.card_battles;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  select * into v_battle from public.card_battles
   where id = p_battle_id and v_user_id in (created_by, opponent_id);
  if not found then
    return null;
  end if;
  if v_battle.closed_at is null and (v_battle.status = 'invited' or v_battle.is_live) then
    perform public.see_player(v_user_id);
  end if;
  v_battle := public.update_card_battle(p_battle_id);
  return public.card_battle_to_json(v_battle, v_user_id);
end;
$$;

-- With whom and with the clubs of which league the caller can play: {"machine_left",
-- "friends": [{"id", "nickname", "avatar_key", "is_here"}], "leagues": [{"id", "name"}]}.
create function public.get_card_battle_options()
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
  if public.app_setting('card_battle_enabled') <> 1 then
    return jsonb_build_object('machine_left', 0, 'friends', '[]'::jsonb, 'leagues', '[]'::jsonb);
  end if;
  return jsonb_build_object(
    'machine_left', public.card_battle_machine_left(v_user_id),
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
         and public.setting_on_for('card_battle_enabled', p.id)),
    'leagues', (
      select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'name', l.name)
                                order by l.is_featured desc, l.sort_order, l.name), '[]'::jsonb)
        from public.leagues l
       where l.is_enabled
         and (exists (select 1 from public.card_battle_clubs(l.id, false))
              or exists (select 1 from public.card_battle_clubs(l.id, true)))));
end;
$$;

-- ---------------------------------------------------------------------------
-- Playing
-- ---------------------------------------------------------------------------

-- Starts a battle, against the machine without a friend. A friend who is here is waited
-- for; otherwise the two step by turns, with a day for each step. In a rematch the other one
-- begins. Returns {"status": "created", "battle"} or {"status": "rejected", "reason"} with
-- not_found (switched off), no_data, too_many_games, not_friends, already_open or
-- declined_today.
create function public.start_card_battle(
  p_request_id uuid,
  p_friend_id uuid default null,
  p_league_id integer default null,
  p_rematch_of uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_battle public.card_battles;
  v_old public.card_battles;
  v_league record;
  v_is_here boolean := false;
  v_first integer := 1;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_request_id is null or p_friend_id = v_user_id then
    raise exception 'invalid_request' using errcode = '22023';
  end if;

  -- One at a time per user, so a repeated request finds what the first created.
  perform pg_advisory_xact_lock(hashtext('start_card_battle'), hashtext(v_user_id::text));
  select * into v_battle from public.card_battles where created_by = v_user_id and request_id = p_request_id;
  if found then
    return jsonb_build_object('status', 'created', 'battle', public.card_battle_to_json(v_battle, v_user_id));
  end if;
  if public.app_setting('card_battle_enabled') <> 1 then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  if p_friend_id is null then
    if public.card_battle_machine_left(v_user_id) = 0 then
      return jsonb_build_object('status', 'rejected', 'reason', 'too_many_games',
                                'limit', public.app_setting('card_battle_machine_per_day'));
    end if;
  else
    -- A block at the same moment either comes first and ends the friendship, or waits and
    -- then deletes the battle.
    perform public.lock_user_pair(v_user_id, p_friend_id);
    if not public.setting_on_for('card_battle_enabled', p_friend_id) or not exists (
      select 1 from public.friends f
       where f.status = 'accepted'
         and ((f.user_id = v_user_id and f.friend_id = p_friend_id)
           or (f.user_id = p_friend_id and f.friend_id = v_user_id))) then
      return jsonb_build_object('status', 'rejected', 'reason', 'not_friends');
    end if;
    -- What was started and left before the first card is not in the way.
    update public.card_battles b
       set status = 'cancelled', closed_at = clock_timestamp(), turn_side = null, turn_ends_at = null
     where b.closed_at is null and b.joined_at is null and b.status = 'playing' and b.turn_side = 1
       and ((b.created_by = v_user_id and b.opponent_id = p_friend_id)
         or (b.created_by = p_friend_id and b.opponent_id = v_user_id));
    if exists (
      select 1 from public.card_battles b
       where b.closed_at is null and b.turn_ends_at > now()
         and ((b.created_by = v_user_id and b.opponent_id = p_friend_id)
           or (b.created_by = p_friend_id and b.opponent_id = v_user_id))) then
      return jsonb_build_object('status', 'rejected', 'reason', 'already_open');
    end if;
    if (select count(*) from public.card_battles b
         where b.created_by = v_user_id and b.opponent_id = p_friend_id
           and (b.status = 'declined' or b.status = 'expired')
           and b.created_at > now() - interval '2 days'
           and public.game_day(b.created_at) = public.game_day(now()))
       >= public.app_setting('penalty_refusals_per_friend') then
      return jsonb_build_object('status', 'rejected', 'reason', 'declined_today');
    end if;
    v_is_here := public.is_player_here(p_friend_id) and not exists (
      select 1 from public.card_battles b
       where p_friend_id in (b.created_by, b.opponent_id) and b.is_live and b.closed_at is null
         and b.turn_ends_at > now());
  end if;

  select l.id, l.name, s.is_previous into v_league
    from public.leagues l
    cross join lateral (
      select x.is_previous from (values (false), (true)) as x(is_previous)
       where exists (select 1 from public.card_battle_clubs(l.id, x.is_previous))
       order by x.is_previous limit 1) s
   where l.is_enabled and (p_league_id is null or l.id = p_league_id)
   order by random() limit 1;
  if not found then
    return jsonb_build_object('status', 'rejected', 'reason', 'no_data');
  end if;
  select * into v_old from public.card_battles b
   where b.id = p_rematch_of and v_user_id in (b.created_by, b.opponent_id)
     and p_friend_id is not distinct from case when b.created_by = v_user_id then b.opponent_id else b.created_by end;
  if found then
    -- Side 1 is always who starts this one.
    v_first := case when v_old.first_side = case when v_old.created_by = v_user_id then 1 else 2 end then 2 else 1 end;
  end if;

  insert into public.card_battles (mode, created_by, request_id, opponent_id, status, league_id, league_name,
                                   is_previous, first_side, final_topic, turn_ends_at)
  values (case when p_friend_id is null then 'machine' else 'friend' end, v_user_id, p_request_id, p_friend_id,
          'invited', v_league.id, v_league.name, v_league.is_previous, v_first,
          (array['goals', 'form', 'place'])[1 + floor(random() * 3)::integer],
          now() + make_interval(secs => public.app_setting('card_battle_invite_seconds')))
  returning * into v_battle;
  perform public.deal_card_battle(v_battle.id);
  if v_is_here then
    perform public.see_player(v_user_id);
    perform public.add_card_battle_event(p_friend_id, 'invited_live', v_battle.id);
  else
    perform public.begin_card_battle(v_battle.id, false);
  end if;
  select * into v_battle from public.card_battles where id = v_battle.id;
  return jsonb_build_object('status', 'created', 'battle', public.card_battle_to_json(v_battle, v_user_id));
end;
$$;

-- The friend accepts or declines; the creator stops waiting and begins alone, or calls it
-- off. Returns {"status": "ok", "battle"} or {"status": "rejected", "reason"} with not_found
-- or closed. Repeating it changes nothing.
create function public.answer_card_battle(p_battle_id uuid, p_accept boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_battle public.card_battles;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_accept is null then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  if not exists (select 1 from public.card_battles
                  where id = p_battle_id and v_user_id in (created_by, opponent_id)) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  v_battle := public.update_card_battle(p_battle_id);
  if v_battle.closed_at is not null then
    return jsonb_build_object('status', 'rejected', 'reason', 'closed');
  end if;

  if v_battle.created_by = v_user_id then
    if v_battle.status = 'invited' and p_accept then
      perform public.begin_card_battle(p_battle_id, false);
    elsif v_battle.status = 'invited' then
      update public.card_battles
         set status = 'cancelled', closed_at = clock_timestamp(), turn_ends_at = null where id = p_battle_id;
    end if;
  elsif v_battle.joined_at is null then
    if not p_accept then
      update public.card_battles
         set status = 'declined', closed_at = clock_timestamp(), turn_side = null, turn_ends_at = null
       where id = p_battle_id;
      if v_battle.status = 'playing' then
        perform public.add_card_battle_event(v_battle.created_by, 'declined', p_battle_id);
      end if;
    else
      update public.card_battles set joined_at = clock_timestamp() where id = p_battle_id;
      if v_battle.status = 'invited' then
        perform public.see_player(v_user_id);
        perform public.begin_card_battle(p_battle_id, true);
      elsif v_battle.turn_side = 2 then
        update public.card_battles
           set turn_ends_at = clock_timestamp() + make_interval(hours => public.app_setting('card_battle_answer_hours'))
         where id = p_battle_id;
      end if;
    end if;
  end if;
  select * into v_battle from public.card_battles where id = p_battle_id;
  return jsonb_build_object('status', 'ok', 'battle', public.card_battle_to_json(v_battle, v_user_id));
end;
$$;

-- The caller lays a card, with a topic when it is theirs to say. A repeated or late call
-- changes nothing. Returns {"status": "ok", "battle"} or {"status": "rejected", "reason"}
-- with not_found or closed.
create function public.play_battle_card(
  p_battle_id uuid, p_round integer, p_number integer, p_topic text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_battle public.card_battles;
  v_side integer;
  v_is_caller boolean;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_round is null or p_number is null or p_topic is not null and p_topic not in ('goals', 'form', 'place') then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  if not exists (select 1 from public.card_battles
                  where id = p_battle_id and v_user_id in (created_by, opponent_id)) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  v_battle := public.update_card_battle(p_battle_id);
  if v_battle.status not in ('playing', 'finished') then
    return jsonb_build_object('status', 'rejected', 'reason', 'closed');
  end if;
  v_side := case when v_battle.created_by = v_user_id then 1 else 2 end;
  v_is_caller := v_side = public.card_battle_caller(v_battle);
  if v_battle.status = 'playing' and v_battle.turn_side = v_side and v_battle.round = p_round
     and (v_side = 1 or v_battle.joined_at is not null)
     -- Whoever says the topic and whoever answers cannot be mixed up by a late call.
     and v_is_caller = (p_topic is not null)
     and exists (select 1 from public.card_battle_cards c
                  where c.battle_id = p_battle_id and c.side = v_side and c.number = p_number and c.round is null)
     and not exists (select 1 from public.card_battle_rounds r
                      where r.battle_id = p_battle_id and r.caller = v_side and r.topic = p_topic) then
    perform public.lay_battle_card(p_battle_id, v_side, p_number, p_topic);
    if v_battle.mode = 'machine' then
      perform public.play_card_battle_machine(p_battle_id);
    else
      delete from public.user_events
       where user_id = v_user_id and type = 'card_battle' and payload ->> 'battle_id' = p_battle_id::text
         and code in ('invited', 'your_turn')
         and not exists (select 1 from public.card_battles b
                          where b.id = p_battle_id and b.turn_side = v_side);
    end if;
    select * into v_battle from public.card_battles where id = p_battle_id;
  end if;
  return jsonb_build_object('status', 'ok', 'battle', public.card_battle_to_json(v_battle, v_user_id));
end;
$$;

-- The same as before, for every game that shows who is here.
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
  if public.app_setting('penalty_duels_enabled') = 1 or public.app_setting('more_less_enabled') = 1
     or public.app_setting('card_battle_enabled') = 1 then
    perform public.see_player(auth.uid());
  end if;
end;
$$;

-- The same as before, for either game that uses them.
create or replace function public.leagues_due_for_previous_table()
returns table (league_id integer, season integer)
language sql
stable
security definer
set search_path = ''
as $$
  select t.league_id, t.season - 1
    from public.league_tables t
    join public.leagues x on x.id = t.league_id and x.is_enabled
    left join public.previous_league_tables p on p.league_id = t.league_id
   where public.app_setting('match_data_enabled') = 1
     and exists (select 1 from public.app_settings s
                  where s.key in ('more_less_enabled', 'card_battle_enabled') and s.value > 0)
     and p.season is distinct from t.season - 1
     and coalesce(x.previous_table_requested_at, '-infinity') <= now() - interval '7 days'
   order by t.league_id
   limit 5;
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
               'more_less_machine_per_day', 'card_battle_machine_per_day') and public.is_member(auth.uid()) then
    return greatest(v_value, public.app_setting('member_' || p_key));
  end if;
  return v_value;
end;
$$;

alter table public.shop_ledger drop constraint shop_ledger_type_sign;
alter table public.shop_ledger add constraint shop_ledger_type_sign check (
  case
    when type in ('challenge', 'team_match', 'machine', 'penalty', 'more_less', 'card_battle')
      then amount > 0 and game_at is not null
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
       and (l.type = p_type or l.type in ('penalty', 'more_less', 'card_battle')
                                and p_type in ('penalty', 'more_less', 'card_battle'))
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
    when 'card_battle' then
      (select count(*) from games) >= public.app_setting('shop_penalties_per_week')
    -- There is one a week.
    else false
  end;
$$;

-- The same as before, with the cards.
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
        union all
        select s.user_id, 'card_battle', b.id::text, b.closed_at, false, null
          from public.card_battles b
          cross join lateral (values (1, b.created_by), (2, b.opponent_id)) as s(side, user_id)
         where b.status = 'finished' and b.closed_at > now() - interval '2 days' and s.user_id is not null
           -- Not for who left it.
           and (not b.is_timed_out or b.winner_side = s.side)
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
    v_points := case when v_game.type in ('penalty', 'more_less', 'card_battle')
                       then public.app_setting('shop_penalty_points')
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
    'new_player', 'penalty', 'more_less', 'card_battle'));

create function public.push_card_battle()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.queue_push(new.user_id, 'card_battle', new.id);
  return null;
end;
$$;

create trigger user_events_push_card_battle
  after insert on public.user_events
  for each row when (new.type = 'card_battle')
  execute function public.push_card_battle();

-- The same as before, with the cards.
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
      union all
      select c.id, c.user_id, c.kind, b.id::text, e.code, e.amount,
             case when b.created_by = c.user_id then b.opponent_id else b.created_by end, null
        from claimed c
        join public.user_events e on e.id = c.ref_id
        join public.card_battles b on b.id = (e.payload ->> 'battle_id')::uuid
       where c.kind = 'card_battle' and e.read_at is null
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
               'penalties', count(*) filter (where l.type in ('penalty', 'more_less', 'card_battle')),
               -- Null for who cannot play them.
               'max_penalties', case when public.app_setting('penalty_duels_enabled') = 1
                                           or public.app_setting('more_less_enabled') = 1
                                           or public.app_setting('card_battle_enabled') = 1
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
  public.add_card_battle_event(uuid, text, uuid, integer),
  public.delete_card_battle_events(),
  public.delete_card_battle_invitation(),
  public.delete_open_card_battles_of_blocked(),
  public.card_battle_clubs(integer, boolean),
  public.deal_card_battle(uuid),
  public.card_battle_player(public.card_battles, integer),
  public.card_battle_caller(public.card_battles),
  public.finish_card_battle(uuid, integer, integer, boolean),
  public.resolve_card_battle_round(uuid),
  public.lay_battle_card(uuid, integer, integer, text, boolean),
  public.play_card_battle_machine(uuid),
  public.begin_card_battle(uuid, boolean),
  public.update_card_battle(uuid),
  public.close_card_battles(),
  public.battle_card_to_json(public.card_battle_cards),
  public.card_battle_to_json(public.card_battles, uuid),
  public.card_battle_machine_left(uuid),
  public.push_card_battle(),
  public.get_card_battles(),
  public.get_card_battle(uuid),
  public.get_card_battle_options(),
  public.start_card_battle(uuid, uuid, integer, uuid),
  public.answer_card_battle(uuid, boolean),
  public.play_battle_card(uuid, integer, integer, text)
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_card_battles(),
  public.get_card_battle(uuid),
  public.get_card_battle_options(),
  public.start_card_battle(uuid, uuid, integer, uuid),
  public.answer_card_battle(uuid, boolean),
  public.play_battle_card(uuid, integer, integer, text)
  to authenticated;

select cron.schedule('close-card-battles', '* * * * *', 'select public.close_card_battles()');
