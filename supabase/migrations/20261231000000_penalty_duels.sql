-- Penalty duels: a quick game against a friend or the machine. Both sides shoot five
-- times and dive five times by turns; a shot is saved when the keeper dives where it goes.
-- Contract is verified by supabase/sql_checks/penalty_duels_checks.sql.
-- See docs/core_logic/penalty_duels.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('penalty_duels_enabled', 0, 0, 2,
   'Tizenegyespárbaj (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);
insert into public.app_settings (key, value, min_value, max_value, description) values
  ('penalty_machine_per_day', 3, 0, 1000, 'Tizenegyespárbaj: ennyit játszhat egy játékos egy nap a gép ellen'),
  ('member_penalty_machine_per_day', 10, 0, 1000, 'Tizenegyespárbaj: ennyit játszhat egy klubtag egy nap a gép ellen'),
  ('penalty_first_win_xp', 5, 0, 1000, 'Tizenegyespárbaj: a nap első győzelmének XP-je'),
  ('penalty_answer_hours', 24, 1, 168, 'Tizenegyespárbaj: ennyi óráig lehet válaszolni egy elküldött párbajra'),
  ('penalty_invite_seconds', 120, 30, 600, 'Tizenegyespárbaj: ennyi másodpercig fogadható el egy élő meghívás'),
  ('penalty_turn_seconds', 10, 5, 60, 'Tizenegyespárbaj: élőben ennyi másodperc van választani'),
  ('penalty_refusals_per_friend', 3, 1, 1000,
   'Tizenegyespárbaj: ennyi elutasított vagy lejárt meghívás után aznap már nem hívható ugyanaz a barát'),
  ('shop_penalties_per_week', 3, 0, 1000, 'Bolt: ennyi tizenegyespárbajért jár TippDuck egy héten'),
  ('shop_penalty_points', 1, 0, 1000, 'Bolt: egy végigjátszott tizenegyespárbaj TippDuckja, győzelemtől függetlenül');

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table public.penalty_duels (
  id uuid primary key default gen_random_uuid(),
  -- live: both are here. sent: side 1 gave everything in advance, side 2 answers later.
  mode text not null check (mode in ('machine', 'live', 'sent')),
  created_by uuid not null references public.profiles (id) on delete cascade,
  request_id uuid not null,
  -- Null for the machine.
  opponent_id uuid references public.profiles (id) on delete cascade,
  -- cancelled and declined: before it was played. expired: without a result.
  status text not null
    check (status in ('invited', 'playing', 'finished', 'declined', 'cancelled', 'expired')),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  -- Only live: until when both can choose in this turn.
  turn_ends_at timestamptz,
  closed_at timestamptz,
  -- 1 is who created it. Null for a draw and without a result.
  winner_side smallint check (winner_side in (1, 2)),
  xp_1 integer not null default 0,
  xp_2 integer not null default 0,
  unique (created_by, request_id),
  check ((mode = 'machine') = (opponent_id is null)),
  check (opponent_id <> created_by),
  check ((closed_at is null) = (status in ('invited', 'playing')))
);
create index penalty_duels_creator_idx on public.penalty_duels (created_by, created_at desc);
create index penalty_duels_opponent_idx on public.penalty_duels (opponent_id, created_at desc);
create index penalty_duels_open_idx on public.penalty_duels (expires_at) where closed_at is null;
create index penalty_duels_closed_idx on public.penalty_duels (closed_at) where status = 'finished';

create table public.penalty_kicks (
  duel_id uuid not null references public.penalty_duels (id) on delete cascade,
  turn smallint not null check (turn > 0),
  shooter smallint not null check (shooter in (1, 2)),
  -- Where the shooter says it will go, true or not.
  hint text check (hint in ('left', 'middle', 'right')),
  shot text check (shot in ('left', 'middle', 'right')),
  dive text check (dive in ('left', 'middle', 'right')),
  resolved_at timestamptz,
  primary key (duel_id, turn),
  check (resolved_at is null or (shot is not null and dive is not null))
);

-- Who has the app open. Not worth keeping: lost at a crash, deleted within minutes.
create unlogged table public.player_presence (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  seen_at timestamptz not null default now()
);

alter table public.penalty_duels enable row level security;
alter table public.penalty_kicks enable row level security;
alter table public.player_presence enable row level security;
revoke all on table public.penalty_duels, public.penalty_kicks, public.player_presence
  from public, anon, authenticated, service_role;

alter table public.xp_ledger
  drop constraint xp_ledger_source_check,
  add constraint xp_ledger_source_check
    check (source in ('task', 'challenge', 'team_match', 'daily_question', 'badge', 'machine',
                      'first_step', 'penalty'));

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------

create index user_events_penalty_idx
  on public.user_events ((payload ->> 'duel_id')) where type = 'penalty';

create function public.add_penalty_event(p_user_id uuid, p_code text, p_duel_id uuid, p_xp integer default null)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.user_events (user_id, type, code, amount, payload)
  values (p_user_id, 'penalty', p_code, nullif(p_xp, 0), jsonb_build_object('duel_id', p_duel_id));
$$;

create function public.delete_penalty_events()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.user_events where type = 'penalty' and payload ->> 'duel_id' = old.id::text;
  return null;
end;
$$;

create trigger penalty_duels_delete_events
  after delete on public.penalty_duels
  for each row execute function public.delete_penalty_events();

-- An invitation that nobody can accept any more is not news.
create function public.delete_penalty_invitation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.user_events
   where type = 'penalty' and payload ->> 'duel_id' = new.id::text and code in ('invited', 'invited_live');
  return null;
end;
$$;

create trigger penalty_duels_delete_invitation
  after update of status on public.penalty_duels
  for each row when (new.status in ('declined', 'cancelled', 'expired'))
  execute function public.delete_penalty_invitation();

create function public.delete_open_penalty_duels_of_blocked()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.penalty_duels d
   where d.closed_at is null
     and ((d.created_by = new.blocker_id and d.opponent_id = new.blocked_id)
       or (d.created_by = new.blocked_id and d.opponent_id = new.blocker_id));
  return null;
end;
$$;

create trigger blocks_delete_open_penalty_duels
  after insert on public.blocks
  for each row execute function public.delete_open_penalty_duels_of_blocked();

-- ---------------------------------------------------------------------------
-- The game
-- ---------------------------------------------------------------------------

create function public.random_direction(p_except text default null)
returns text
language sql
volatile
set search_path = ''
as $$
  select d from unnest(array['left', 'middle', 'right']) as d
   where d is distinct from p_except
   order by random() limit 1;
$$;

-- Where the machine dives. It only knows the hint and the earlier shots.
create function public.machine_dive(p_duel_id uuid, p_hint text)
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_usual text;
begin
  if p_hint is not null and random() < 0.4 then
    return p_hint;
  end if;
  select k.shot into v_usual
    from public.penalty_kicks k
   where k.duel_id = p_duel_id and k.shooter = 1 and k.resolved_at is not null
   group by k.shot
  having (select count(*) from public.penalty_kicks a
           where a.duel_id = p_duel_id and a.shooter = 1 and a.resolved_at is not null) > 1
   order by count(*) desc, random() limit 1;
  if v_usual is not null and random() < 0.35 then
    return v_usual;
  end if;
  return public.random_direction();
end;
$$;

-- The next turn of a machine or a live duel; side 1 shoots first. The machine chooses
-- its shot here, before the player does anything.
create function public.open_penalty_turn(p_duel_id uuid, p_mode text, p_turn integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_shooter smallint := case when p_turn % 2 = 1 then 1 else 2 end;
  v_shot text;
  v_hint text;
begin
  if p_mode = 'machine' and v_shooter = 2 then
    v_shot := public.random_direction();
    if random() < 0.8 then
      v_hint := case when random() < 0.45 then v_shot else public.random_direction(v_shot) end;
    end if;
  end if;
  insert into public.penalty_kicks (duel_id, turn, shooter, hint, shot)
  values (p_duel_id, p_turn, v_shooter, v_hint, v_shot);
end;
$$;

-- Ends a duel with what was played. The first win of the Hungarian day is worth XP.
create function public.finish_penalty_duel(p_duel_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_duel public.penalty_duels;
  v_goals_1 integer;
  v_goals_2 integer;
  v_side smallint;
  v_winner uuid;
  v_xp integer := 0;
begin
  select count(*) filter (where shooter = 1 and shot <> dive),
         count(*) filter (where shooter = 2 and shot <> dive)
    into v_goals_1, v_goals_2
    from public.penalty_kicks where duel_id = p_duel_id and resolved_at is not null;
  v_side := case when v_goals_1 > v_goals_2 then 1 when v_goals_2 > v_goals_1 then 2 end;
  update public.penalty_duels
     set status = 'finished', closed_at = clock_timestamp(), turn_ends_at = null, winner_side = v_side
   where id = p_duel_id
  returning * into v_duel;

  v_winner := case v_side when 1 then v_duel.created_by when 2 then v_duel.opponent_id end;
  if v_winner is not null and public.app_setting('penalty_first_win_xp') > 0 then
    insert into public.xp_ledger (user_id, source, reference_id, amount)
    values (v_winner, 'penalty', 'first_win:' || public.game_day(now()),
            public.app_setting('penalty_first_win_xp'))
    on conflict do nothing
    returning amount into v_xp;
    v_xp := coalesce(v_xp, 0);
    update public.penalty_duels
       set xp_1 = case when v_side = 1 then v_xp else 0 end,
           xp_2 = case when v_side = 2 then v_xp else 0 end
     where id = p_duel_id;
  end if;

  -- Whoever answered saw the result at once.
  if v_duel.mode = 'sent' then
    perform public.add_penalty_event(
      v_duel.created_by,
      case when v_side is null then 'draw' when v_side = 1 then 'won' else 'lost' end,
      p_duel_id, case when v_side = 1 then v_xp end);
  end if;
end;
$$;

-- Counts the current turn once both have chosen, and opens the next one or ends the duel.
-- The caller holds the row of the duel.
create function public.resolve_penalty_turn(p_duel_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- For the pictures of the last kick, before the time of the next one starts.
  c_pause constant interval := interval '3 seconds';
  -- Two who always choose the same must not play for ever.
  c_last_turn constant integer := 30;
  v_mode text;
  v_turn integer;
  v_goals_1 integer;
  v_goals_2 integer;
  v_left_1 integer;
  v_left_2 integer;
begin
  update public.penalty_kicks
     set resolved_at = clock_timestamp()
   where duel_id = p_duel_id and shot is not null and dive is not null and resolved_at is null
     and turn = (select min(turn) from public.penalty_kicks
                  where duel_id = p_duel_id and resolved_at is null)
  returning turn into v_turn;
  if not found then
    return;
  end if;
  select mode into v_mode from public.penalty_duels where id = p_duel_id;
  if v_mode = 'sent' then
    -- All ten are played, and a draw stays a draw.
    if v_turn = 10 then
      perform public.finish_penalty_duel(p_duel_id);
    end if;
    return;
  end if;

  select count(*) filter (where shooter = 1 and shot <> dive),
         count(*) filter (where shooter = 2 and shot <> dive),
         greatest(5 - count(*) filter (where shooter = 1), 0),
         greatest(5 - count(*) filter (where shooter = 2), 0)
    into v_goals_1, v_goals_2, v_left_1, v_left_2
    from public.penalty_kicks where duel_id = p_duel_id and resolved_at is not null;
  -- Nothing can change it any more; from the sixth kicks on, one more goal from as many.
  if (v_turn <= 10 or v_turn % 2 = 0)
       and (v_goals_1 > v_goals_2 + v_left_2 or v_goals_2 > v_goals_1 + v_left_1)
     or v_turn >= c_last_turn then
    perform public.finish_penalty_duel(p_duel_id);
    return;
  end if;
  perform public.open_penalty_turn(p_duel_id, v_mode, v_turn + 1);
  if v_mode = 'live' then
    update public.penalty_duels
       set turn_ends_at = clock_timestamp() + c_pause
                          + make_interval(secs => public.app_setting('penalty_turn_seconds'))
     where id = p_duel_id;
  end if;
end;
$$;

-- What the time decides about one duel. Returns it as it is then, locked.
create function public.update_penalty_duel(p_duel_id uuid)
returns public.penalty_duels
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- A choice sent in the last moment still arrives.
  c_grace constant interval := interval '1 second';
  -- While somebody is there, their app asks every second.
  c_left_alone constant interval := interval '1 minute';
  v_duel public.penalty_duels;
  v_now timestamptz;
begin
  select * into v_duel from public.penalty_duels where id = p_duel_id for update;
  if not found or v_duel.closed_at is not null then
    return v_duel;
  end if;
  v_now := clock_timestamp();

  if v_duel.mode = 'live' and v_duel.status = 'playing' then
    if v_now > v_duel.turn_ends_at + c_left_alone then
      update public.penalty_duels
         set status = 'expired', closed_at = v_now, turn_ends_at = null where id = p_duel_id;
    elsif v_now > v_duel.turn_ends_at + c_grace then
      update public.penalty_kicks
         set shot = coalesce(shot, 'middle'), dive = coalesce(dive, 'middle')
       where duel_id = p_duel_id and resolved_at is null;
      perform public.resolve_penalty_turn(p_duel_id);
    end if;
  elsif v_now >= v_duel.expires_at then
    if v_duel.mode = 'sent' and v_duel.status = 'playing' then
      -- Whoever stops in the middle stays in the middle.
      update public.penalty_kicks
         set shot = coalesce(shot, 'middle'), dive = coalesce(dive, 'middle'), resolved_at = v_now
       where duel_id = p_duel_id and resolved_at is null;
      perform public.finish_penalty_duel(p_duel_id);
    else
      update public.penalty_duels set status = 'expired', closed_at = v_now where id = p_duel_id;
      if v_duel.mode = 'sent' then
        perform public.add_penalty_event(v_duel.created_by, 'expired', p_duel_id);
      end if;
    end if;
  end if;
  select * into v_duel from public.penalty_duels where id = p_duel_id;
  return v_duel;
end;
$$;

-- Every minute: the duels nobody looks at.
create function public.close_penalty_duels()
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
    select id from public.penalty_duels
     where closed_at is null
       and (expires_at <= now() and not (mode = 'live' and status = 'playing')
            or turn_ends_at < now() - interval '1 minute')
     order by id
  loop
    begin
      perform public.update_penalty_duel(v_id);
      v_count := v_count + 1;
    exception when others then
      raise warning 'penalty duel % was not closed: % (%)', v_id, sqlerrm, sqlstate;
    end;
  end loop;
  delete from public.player_presence where seen_at < now() - interval '5 minutes';
  return v_count;
end;
$$;

-- ---------------------------------------------------------------------------
-- Reading
-- ---------------------------------------------------------------------------

create function public.next_penalty_win_xp(p_user_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select case when exists (
    select 1 from public.xp_ledger x
     where x.user_id = p_user_id and x.source = 'penalty'
       and x.reference_id = 'first_win:' || public.game_day(now()))
    then 0 else public.app_setting('penalty_first_win_xp') end;
$$;

-- A duel from the view of one of its players. Only what is already counted shows what the
-- other one chose. Null for a player who blocked the other, or was blocked.
create function public.penalty_duel_to_json(p_duel public.penalty_duels, p_viewer uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', p_duel.id,
    'mode', p_duel.mode,
    'status', p_duel.status,
    'is_creator', me.side = 1,
    'created_at', p_duel.created_at,
    'expires_at', p_duel.expires_at,
    'closed_at', p_duel.closed_at,
    'opponent', case when p_duel.opponent_id is not null then
      jsonb_build_object('id', o.id, 'nickname', o.nickname, 'avatar_key', o.avatar_key) end,
    'result', case when p_duel.status = 'finished' then
      case when p_duel.winner_side is null then 'draw'
           when p_duel.winner_side = me.side then 'won' else 'lost' end end,
    'xp', case when me.side = 1 then p_duel.xp_1 else p_duel.xp_2 end,
    -- What the next win of today is worth.
    'next_win_xp', public.next_penalty_win_xp(p_viewer),
    'kicks', case when s.is_hidden then '[]'::jsonb else (
      select coalesce(jsonb_agg(jsonb_build_object(
               'turn', k.turn, 'is_mine', k.shooter = me.side, 'hint', k.hint,
               'shot', k.shot, 'dive', k.dive) order by k.turn), '[]'::jsonb)
        from public.penalty_kicks k where k.duel_id = p_duel.id and k.resolved_at is not null) end,
    'current', case when p_duel.status in ('invited', 'playing') and not s.is_hidden then (
      select jsonb_build_object(
               'turn', k.turn,
               'is_mine', k.shooter = me.side,
               'hint', k.hint,
               'my_choice', case when k.shooter = me.side then k.shot else k.dive end,
               -- Not the time itself: the clock of a phone may be wrong.
               'ms_left', case when p_duel.turn_ends_at is not null then
                 greatest(0, (extract(epoch from p_duel.turn_ends_at - clock_timestamp()) * 1000)::integer) end)
        from public.penalty_kicks k
       where k.duel_id = p_duel.id and k.resolved_at is null
       order by k.turn limit 1) end)
    from (select case when p_duel.created_by = p_viewer then 1 else 2 end as side) me
    cross join lateral (
      -- Whoever sent it learns nothing before the end.
      select p_duel.mode = 'sent' and me.side = 1 and p_duel.status <> 'finished' as is_hidden) s
    left join public.public_profiles o
      on o.id = case when me.side = 1 then p_duel.opponent_id else p_duel.created_by end
   where p_viewer in (p_duel.created_by, p_duel.opponent_id)
     and (p_duel.mode = 'machine' or o.id is not null);
$$;

create function public.penalty_machine_left(p_user_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(0, public.app_setting('penalty_machine_per_day') - count(*))::integer
    from public.penalty_duels d
   where d.created_by = p_user_id and d.mode = 'machine'
     and d.created_at > now() - interval '2 days'
     and public.game_day(d.created_at) = public.game_day(now());
$$;

-- The caller's duels: the open ones and those that ended in the last two days.
create function public.get_penalty_duels()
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
  if public.app_setting('penalty_duels_enabled') <> 1 then
    return '[]'::jsonb;
  end if;
  for v_id in
    select id from public.penalty_duels
     where v_user_id in (created_by, opponent_id) and closed_at is null and expires_at <= now()
       and not (mode = 'live' and status = 'playing')
     order by id
  loop
    perform public.update_penalty_duel(v_id);
  end loop;
  return coalesce((
    select jsonb_agg(x.duel order by x.created_at desc)
      from (select d.created_at, public.penalty_duel_to_json(d, v_user_id) as duel
              from public.penalty_duels d
             where v_user_id in (d.created_by, d.opponent_id)
               and (d.closed_at is null
                    or d.status = 'finished' and d.closed_at > now() - interval '2 days')
             order by d.closed_at desc nulls first, d.created_at desc
             limit 50) x
     where x.duel is not null), '[]'::jsonb);
end;
$$;

-- One duel, or null. The app asks for a live one every second.
create function public.get_penalty_duel(p_duel_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_duel public.penalty_duels;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not exists (select 1 from public.penalty_duels
                  where id = p_duel_id and v_user_id in (created_by, opponent_id)) then
    return null;
  end if;
  v_duel := public.update_penalty_duel(p_duel_id);
  if v_duel.mode = 'live' and v_duel.closed_at is null then
    perform public.see_player(v_user_id);
  end if;
  return public.penalty_duel_to_json(v_duel, v_user_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- Who is here
-- ---------------------------------------------------------------------------

create function public.see_player(p_user_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.player_presence as p (user_id, seen_at) values (p_user_id, clock_timestamp())
  on conflict (user_id) do update set seen_at = excluded.seen_at;
$$;

-- The open app calls it twice a minute.
create function public.report_presence()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('penalty_duels_enabled') = 1 then
    perform public.see_player(auth.uid());
  end if;
end;
$$;

create function public.is_player_here(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.player_presence
                  where user_id = p_user_id and seen_at > now() - interval '75 seconds');
$$;

-- Whom the caller can play with: {"machine_left", "friends": [{"id", "nickname",
-- "avatar_key", "is_here"}]}, who is here first.
create function public.get_penalty_opponents()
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
  if public.app_setting('penalty_duels_enabled') <> 1 then
    return jsonb_build_object('machine_left', 0, 'friends', '[]'::jsonb);
  end if;
  return jsonb_build_object(
    'machine_left', public.penalty_machine_left(v_user_id),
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
         and public.setting_on_for('penalty_duels_enabled', p.id)));
end;
$$;

-- ---------------------------------------------------------------------------
-- Playing
-- ---------------------------------------------------------------------------

create function public.is_five_directions(p_directions text[])
returns boolean
language sql
immutable
set search_path = ''
as $$
  select coalesce(array_ndims(p_directions) = 1 and cardinality(p_directions) = 5
                  and p_directions <@ array['left', 'middle', 'right'], false);
$$;

-- Starts a duel: against the machine without a friend, live with p_is_live, otherwise
-- with the five shots and the five dives of the caller. Returns {"status": "created",
-- "duel"} or {"status": "rejected", "reason"} with not_found (switched off), too_many_games,
-- not_friends, already_open, declined_today, or for a live one not_here.
create function public.start_penalty_duel(
  p_request_id uuid,
  p_friend_id uuid default null,
  p_is_live boolean default false,
  p_shots text[] default null,
  p_dives text[] default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_mode text := case when p_friend_id is null then 'machine' when p_is_live then 'live' else 'sent' end;
  v_duel public.penalty_duels;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_request_id is null or p_is_live is null or p_friend_id = v_user_id
     or v_mode = 'sent' and not (public.is_five_directions(p_shots) and public.is_five_directions(p_dives)) then
    raise exception 'invalid_request' using errcode = '22023';
  end if;

  -- One at a time per user, so a repeated request finds what the first created.
  perform pg_advisory_xact_lock(hashtext('start_penalty_duel'), hashtext(v_user_id::text));
  select * into v_duel
    from public.penalty_duels where created_by = v_user_id and request_id = p_request_id;
  if found then
    return jsonb_build_object('status', 'created', 'duel', public.penalty_duel_to_json(v_duel, v_user_id));
  end if;
  if public.app_setting('penalty_duels_enabled') <> 1 then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;

  if v_mode = 'machine' then
    if public.penalty_machine_left(v_user_id) = 0 then
      return jsonb_build_object('status', 'rejected', 'reason', 'too_many_games',
                                'limit', public.app_setting('penalty_machine_per_day'));
    end if;
  else
    -- A block at the same moment either comes first and ends the friendship, or waits
    -- and then deletes the duel.
    perform public.lock_user_pair(v_user_id, p_friend_id);
    if not public.setting_on_for('penalty_duels_enabled', p_friend_id) or not exists (
      select 1 from public.friends f
       where f.status = 'accepted'
         and ((f.user_id = v_user_id and f.friend_id = p_friend_id)
           or (f.user_id = p_friend_id and f.friend_id = v_user_id))) then
      return jsonb_build_object('status', 'rejected', 'reason', 'not_friends');
    end if;
    if exists (
      select 1 from public.penalty_duels d
       where d.closed_at is null
         and (d.expires_at > now() or d.status = 'playing')
         and ((d.created_by = v_user_id and d.opponent_id = p_friend_id)
           or (d.created_by = p_friend_id and d.opponent_id = v_user_id))) then
      return jsonb_build_object('status', 'rejected', 'reason', 'already_open');
    end if;
    if (select count(*) from public.penalty_duels d
         where d.created_by = v_user_id and d.opponent_id = p_friend_id
           and d.status in ('declined', 'expired', 'cancelled')
           and d.created_at > now() - interval '2 days'
           and public.game_day(d.created_at) = public.game_day(now()))
       >= public.app_setting('penalty_refusals_per_friend') then
      return jsonb_build_object('status', 'rejected', 'reason', 'declined_today');
    end if;
    if v_mode = 'live' and (not public.is_player_here(p_friend_id) or exists (
      select 1 from public.penalty_duels d
       where d.mode = 'live' and d.status = 'playing' and d.turn_ends_at > now()
         and p_friend_id in (d.created_by, d.opponent_id))) then
      return jsonb_build_object('status', 'rejected', 'reason', 'not_here');
    end if;
  end if;

  insert into public.penalty_duels (mode, created_by, request_id, opponent_id, status, expires_at)
  values (v_mode, v_user_id, p_request_id, p_friend_id,
          case when v_mode = 'machine' then 'playing' else 'invited' end,
          now() + case v_mode
            when 'live' then make_interval(secs => public.app_setting('penalty_invite_seconds'))
            when 'sent' then make_interval(hours => public.app_setting('penalty_answer_hours'))
            else interval '1 day' end)
  returning * into v_duel;
  if v_mode = 'sent' then
    -- Whoever answers shoots first.
    insert into public.penalty_kicks (duel_id, turn, shooter, shot, dive)
    select v_duel.id, 2 * n - 1, 2, null, p_dives[n] from generate_series(1, 5) as n
    union all
    select v_duel.id, 2 * n, 1, p_shots[n], null from generate_series(1, 5) as n;
  else
    perform public.open_penalty_turn(v_duel.id, v_mode, 1);
  end if;
  if v_mode <> 'machine' then
    perform public.add_penalty_event(
      p_friend_id, case v_mode when 'live' then 'invited_live' else 'invited' end, v_duel.id);
  end if;
  if v_mode = 'live' then
    perform public.see_player(v_user_id);
  end if;
  return jsonb_build_object('status', 'created', 'duel', public.penalty_duel_to_json(v_duel, v_user_id));
end;
$$;

-- Accepts a live invitation, declines any, or calls off the caller's own. Returns
-- {"status": "ok", "duel"} or {"status": "rejected", "reason"} with not_found or closed.
create function public.answer_penalty_duel(p_duel_id uuid, p_accept boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_duel public.penalty_duels;
  v_is_mine boolean;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_accept is null then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  if not exists (select 1 from public.penalty_duels
                  where id = p_duel_id and v_user_id in (created_by, opponent_id)) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  v_duel := public.update_penalty_duel(p_duel_id);
  v_is_mine := v_duel.created_by = v_user_id;
  if v_duel.status = 'playing' and p_accept and v_duel.mode = 'live' then
    -- Accepted already.
    return jsonb_build_object('status', 'ok', 'duel', public.penalty_duel_to_json(v_duel, v_user_id));
  end if;
  if v_duel.status is distinct from 'invited' then
    return jsonb_build_object('status', 'rejected', 'reason', 'closed');
  end if;
  if p_accept and (v_is_mine or v_duel.mode <> 'live') then
    raise exception 'invalid_request' using errcode = '22023';
  end if;

  if not p_accept then
    update public.penalty_duels
       set status = case when v_is_mine then 'cancelled' else 'declined' end, closed_at = clock_timestamp()
     where id = p_duel_id returning * into v_duel;
  elsif not exists (select 1 from public.player_presence
                     where user_id = v_duel.created_by
                       and seen_at > clock_timestamp() - interval '15 seconds') then
    -- Whoever invited does not wait any more.
    update public.penalty_duels
       set status = 'cancelled', closed_at = clock_timestamp() where id = p_duel_id;
    return jsonb_build_object('status', 'rejected', 'reason', 'closed');
  else
    update public.penalty_duels
       set status = 'playing',
           turn_ends_at = clock_timestamp() + interval '3 seconds'
                          + make_interval(secs => public.app_setting('penalty_turn_seconds'))
     where id = p_duel_id returning * into v_duel;
  end if;
  return jsonb_build_object('status', 'ok', 'duel', public.penalty_duel_to_json(v_duel, v_user_id));
end;
$$;

-- What the shooter tells the keeper in a live duel, before the shot. The last one counts.
create function public.hint_penalty(p_duel_id uuid, p_turn integer, p_direction text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_direction not in ('left', 'middle', 'right') then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  update public.penalty_kicks k
     set hint = p_direction
    from public.penalty_duels d
   where d.id = p_duel_id and d.mode = 'live' and d.status = 'playing'
     and k.duel_id = d.id and k.turn = p_turn and k.resolved_at is null and k.shot is null
     and v_user_id = case k.shooter when 1 then d.created_by else d.opponent_id end;
end;
$$;

-- The shot or the dive of the caller in a turn; the first one counts. A repeated or late
-- call changes nothing. Returns {"status": "ok", "duel"} or {"status": "rejected",
-- "reason"} with not_found or closed.
create function public.choose_penalty(
  p_duel_id uuid, p_turn integer, p_direction text, p_hint text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_duel public.penalty_duels;
  v_side smallint;
  v_kick public.penalty_kicks;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_turn is null or p_direction is null or p_direction not in ('left', 'middle', 'right')
     or p_hint not in ('left', 'middle', 'right') then
    raise exception 'invalid_request' using errcode = '22023';
  end if;
  if not exists (select 1 from public.penalty_duels
                  where id = p_duel_id and v_user_id in (created_by, opponent_id)) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  v_duel := public.update_penalty_duel(p_duel_id);
  v_side := case when v_duel.created_by = v_user_id then 1 else 2 end;
  if v_duel.closed_at is not null then
    -- With the result, in case the answer to the last choice was lost.
    return case when v_duel.status = 'finished'
      then jsonb_build_object('status', 'ok', 'duel', public.penalty_duel_to_json(v_duel, v_user_id))
      else jsonb_build_object('status', 'rejected', 'reason', 'closed') end;
  end if;
  if v_duel.status = 'invited' and v_duel.mode = 'live' or v_duel.mode = 'sent' and v_side = 1 then
    raise exception 'invalid_request' using errcode = '22023';
  end if;

  select * into v_kick from public.penalty_kicks
   where duel_id = p_duel_id and resolved_at is null order by turn limit 1;
  if v_kick.turn = p_turn then
    if v_kick.shooter = v_side then
      update public.penalty_kicks
         set shot = p_direction,
             hint = case when v_duel.mode = 'sent' then null else coalesce(p_hint, hint) end,
             dive = case when v_duel.mode = 'machine'
                         then public.machine_dive(p_duel_id, p_hint) else dive end
       where duel_id = p_duel_id and turn = p_turn and shot is null;
    else
      update public.penalty_kicks set dive = p_direction
       where duel_id = p_duel_id and turn = p_turn and dive is null;
    end if;
    if v_duel.status = 'invited' then
      update public.penalty_duels set status = 'playing' where id = p_duel_id;
    end if;
    perform public.resolve_penalty_turn(p_duel_id);
    select * into v_duel from public.penalty_duels where id = p_duel_id;
  end if;
  return jsonb_build_object('status', 'ok', 'duel', public.penalty_duel_to_json(v_duel, v_user_id));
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
  if p_key in ('machine_games_per_day', 'challenges_per_day', 'penalty_machine_per_day') and public.is_member(auth.uid()) then
    return greatest(v_value, public.app_setting('member_' || p_key));
  end if;
  return v_value;
end;
$$;

alter table public.shop_ledger drop constraint shop_ledger_type_sign;
alter table public.shop_ledger add constraint shop_ledger_type_sign check (
  case
    when type in ('challenge', 'team_match', 'machine', 'penalty') then amount > 0 and game_at is not null
    when type in ('purchase', 'rescue') then amount < 0 and game_at is null
    when type = 'adjustment' then amount <> 0 and game_at is null
    else false
  end);

-- The same as before, with the penalty duels.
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
     where l.user_id = p_user_id and l.type = p_type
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
    -- There is one a week.
    else false
  end;
$$;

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
      ) g
     where (p_user_id is null or g.user_id = p_user_id)
       and public.setting_on_for('shop_enabled', g.user_id)
       and not exists (
         select 1 from public.shop_ledger l
          where l.user_id = g.user_id and l.type = g.type and l.reference_id = g.reference_id)
     -- Always in the same order, so that parallel runs cannot block each other.
     order by g.user_id, g.ended_at, g.reference_id
  loop
    -- A penalty duel only takes a minute, so a win is worth nothing more.
    v_points := case when v_game.type = 'penalty' then public.app_setting('shop_penalty_points')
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
    'new_player', 'penalty'));

create function public.push_penalty()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.queue_push(new.user_id, 'penalty', new.id);
  return null;
end;
$$;

create trigger user_events_push_penalty
  after insert on public.user_events
  for each row when (new.type = 'penalty')
  execute function public.push_penalty();

-- The same as before, with the penalty duels.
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

-- The same as before, with the penalty duels of the week.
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
               'penalties', count(*) filter (where l.type = 'penalty'),
               -- Null for who cannot play them.
               'max_penalties', case when public.app_setting('penalty_duels_enabled') = 1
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
  public.add_penalty_event(uuid, text, uuid, integer),
  public.delete_penalty_events(),
  public.delete_penalty_invitation(),
  public.delete_open_penalty_duels_of_blocked(),
  public.random_direction(text),
  public.machine_dive(uuid, text),
  public.open_penalty_turn(uuid, text, integer),
  public.finish_penalty_duel(uuid),
  public.resolve_penalty_turn(uuid),
  public.update_penalty_duel(uuid),
  public.close_penalty_duels(),
  public.next_penalty_win_xp(uuid),
  public.penalty_duel_to_json(public.penalty_duels, uuid),
  public.penalty_machine_left(uuid),
  public.see_player(uuid),
  public.is_player_here(uuid),
  public.is_five_directions(text[]),
  public.push_penalty(),
  public.get_penalty_duels(),
  public.get_penalty_duel(uuid),
  public.report_presence(),
  public.get_penalty_opponents(),
  public.start_penalty_duel(uuid, uuid, boolean, text[], text[]),
  public.answer_penalty_duel(uuid, boolean),
  public.hint_penalty(uuid, integer, text),
  public.choose_penalty(uuid, integer, text, text)
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_penalty_duels(),
  public.get_penalty_duel(uuid),
  public.report_presence(),
  public.get_penalty_opponents(),
  public.start_penalty_duel(uuid, uuid, boolean, text[], text[]),
  public.answer_penalty_duel(uuid, boolean),
  public.hint_penalty(uuid, integer, text),
  public.choose_penalty(uuid, integer, text, text)
  to authenticated;

select cron.schedule('close-penalty-duels', '* * * * *', 'select public.close_penalty_duels()');
