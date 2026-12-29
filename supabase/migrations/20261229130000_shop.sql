-- A shop for what is earned by playing with others. The third reward beside
-- TippCoin (the stake) and XP (the level): points for finished games without a
-- stake, spent on things that the others see.
-- Contract is verified by supabase/sql_checks/shop_checks.sql.
-- See docs/core_logic/shop.md.
--
-- Points are never sold, sent or paid out, and nothing here gives an advantage
-- over another player.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('shop_enabled', 0, 0, 2,
   'Bolt és pacsi (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);
insert into public.app_settings (key, value, min_value, max_value, description) values
  ('shop_game_points', 1, 0, 100, 'Pacsi egy végigjátszott közös játékért'),
  ('shop_win_points', 1, 0, 100, 'Pacsi ezen felül a győzelemért'),
  ('shop_challenges_per_week', 3, 0, 100, 'Pacsi: ennyi kihívásért jár egy héten'),
  ('shop_same_friend_per_week', 2, 0, 100, 'Pacsi: ebből ennyi lehet ugyanazzal a baráttal'),
  ('shop_machine_per_week', 3, 0, 100, 'Pacsi: ennyi gép elleni játékért jár egy héten');

-- ---------------------------------------------------------------------------
-- Points
-- ---------------------------------------------------------------------------

-- One final row for each movement. The balance is the balance_after of the newest
-- row, so the two cannot differ. post_shop_points() is the only writer.
create table public.shop_ledger (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  type text not null,
  amount integer not null,
  balance_after integer not null check (balance_after >= 0),
  -- The game, the code of the item, or the id of a correction.
  reference_id text not null check (btrim(reference_id) <> ''),
  -- When the game ended: the weekly limits count by it.
  game_at timestamptz,
  created_at timestamptz not null default now(),
  constraint shop_ledger_type_sign check (
    case
      when type in ('challenge', 'team_match', 'machine') then amount > 0 and game_at is not null
      when type = 'purchase' then amount < 0 and game_at is null
      when type = 'adjustment' then amount <> 0 and game_at is null
      else false
    end),
  constraint shop_ledger_reference_unique unique (user_id, type, reference_id)
);

create index shop_ledger_user_id_id_idx on public.shop_ledger (user_id, id desc);

create function public.guard_shop_ledger_rewrite()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'DELETE' and not exists (select 1 from public.profiles where id = old.user_id) then
    return old;
  end if;
  raise exception 'shop_ledger is append-only' using errcode = 'insufficient_privilege';
end;
$$;

create trigger shop_ledger_append_only
  before update or delete on public.shop_ledger
  for each row execute function public.guard_shop_ledger_rewrite();

create function public.shop_balance(p_user_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select l.balance_after from public.shop_ledger l
     where l.user_id = p_user_id order by l.id desc limit 1), 0);
$$;

-- Puts everything that moves or counts the points of one user in order.
create function public.lock_shop_points(p_user_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  select pg_advisory_xact_lock(hashtext('shop_points'), hashtext(p_user_id::text));
$$;

-- Repeating a call with the same reference changes nothing and answers false.
-- Raises SH001 when the balance is too low.
create function public.post_shop_points(
  p_user_id uuid, p_type text, p_amount integer, p_reference_id text, p_game_at timestamptz default null
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_balance integer;
begin
  perform public.lock_shop_points(p_user_id);
  if exists (select 1 from public.shop_ledger
              where user_id = p_user_id and type = p_type and reference_id = p_reference_id) then
    return false;
  end if;
  v_balance := public.shop_balance(p_user_id);
  if v_balance + p_amount < 0 then
    raise exception 'not_enough_points' using errcode = 'SH001';
  end if;
  insert into public.shop_ledger (user_id, type, amount, balance_after, reference_id, game_at)
  values (p_user_id, p_type, p_amount, v_balance + p_amount, p_reference_id, p_game_at);
  return true;
end;
$$;

-- What a game of this type can still bring this week is limited, so that a second
-- account or an arranged result is not worth more than playing a lot.
create function public.shop_limit_reached(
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
    -- There is one a week.
    else false
  end;
$$;

-- Gives the points of the games that ended in the last two days, to one user or
-- to everyone. Not a part of closing the games: a failure here cannot stop them,
-- and the next run makes up for it. Safe to repeat.
create function public.award_shop_points(p_user_id uuid default null)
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
      ) g
     where (p_user_id is null or g.user_id = p_user_id)
       and public.setting_on_for('shop_enabled', g.user_id)
       and not exists (
         select 1 from public.shop_ledger l
          where l.user_id = g.user_id and l.type = g.type and l.reference_id = g.reference_id)
     -- Always in the same order, so that parallel runs cannot block each other.
     order by g.user_id, g.ended_at, g.reference_id
  loop
    v_points := public.app_setting('shop_game_points')
              + case when v_game.is_won then public.app_setting('shop_win_points') else 0 end;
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

-- What the caller got for a game (for a team match, the id of its round): null
-- while the shop is off, 0 for a game that
-- brought nothing.
create function public.get_shop_reward(p_type text, p_game_id uuid)
returns integer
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
  if not public.setting_on_for('shop_enabled', v_user_id) then
    return null;
  end if;
  -- So that a game that ended just now shows at once.
  perform public.award_shop_points(v_user_id);
  return coalesce((
    select l.amount from public.shop_ledger l
     where l.user_id = v_user_id and l.type = p_type and l.reference_id = p_game_id::text
       and l.game_at is not null), 0);
end;
$$;

-- Manual correction from the dashboard.
create function public.admin_adjust_shop_points(
  p_user_id uuid, p_amount integer, p_reference_id text default gen_random_uuid()::text
)
returns boolean
language sql
security definer
set search_path = ''
as $$
  select public.post_shop_points(p_user_id, 'adjustment', p_amount, p_reference_id);
$$;

-- ---------------------------------------------------------------------------
-- Items
-- ---------------------------------------------------------------------------

-- The app has the name and the picture of every code, and leaves out what it does
-- not know. Prices can be changed without a release; what was bought stays.
create table public.shop_items (
  code text primary key check (code ~ '^[a-z0-9_]{3,40}$'),
  kind text not null check (kind in ('phrases', 'celebration', 'challenge_card')),
  price integer not null check (price > 0),
  sort_order integer not null,
  is_enabled boolean not null default true
);

comment on table public.shop_items is
  'What points can buy. Never an advantage over another player, and never a random content.';

create trigger shop_items_log_change
  after insert or update or delete on public.shop_items
  for each row execute function public.log_setting_change();

insert into public.shop_items (sort_order, kind, price, code) values
  (1, 'phrases', 5, 'phrases_banter'),
  (2, 'phrases', 5, 'phrases_praise'),
  (3, 'phrases', 5, 'phrases_fans'),
  (11, 'celebration', 10, 'celebration_confetti'),
  (12, 'celebration', 10, 'celebration_fireworks'),
  (13, 'celebration', 10, 'celebration_scarves'),
  (21, 'challenge_card', 10, 'card_night'),
  (22, 'challenge_card', 10, 'card_derby'),
  (23, 'challenge_card', 10, 'card_final');

create table public.user_items (
  user_id uuid not null references public.profiles (id) on delete cascade,
  item_code text not null references public.shop_items (code),
  created_at timestamptz not null default now(),
  primary key (user_id, item_code)
);
create index user_items_item_code_idx on public.user_items (item_code);

-- What the user shows to others. Null: the plain one.
create table public.shop_looks (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  celebration text,
  challenge_card text,
  foreign key (user_id, celebration) references public.user_items (user_id, item_code) on delete cascade,
  foreign key (user_id, challenge_card) references public.user_items (user_id, item_code) on delete cascade
);

-- One ready-made sentence to the other after a challenge. The text is in the app.
create table public.challenge_phrases (
  challenge_id uuid not null,
  user_id uuid not null,
  phrase text not null check (phrase ~ '^[a-z]+_[1-9]$'),
  created_at timestamptz not null default now(),
  primary key (challenge_id, user_id),
  foreign key (challenge_id, user_id)
    references public.challenge_participants (challenge_id, user_id) on delete cascade
);

alter table public.shop_ledger enable row level security;
alter table public.shop_items enable row level security;
alter table public.user_items enable row level security;
alter table public.shop_looks enable row level security;
alter table public.challenge_phrases enable row level security;
revoke all on table public.shop_ledger, public.shop_items, public.user_items, public.shop_looks,
  public.challenge_phrases
  from public, anon, authenticated, service_role;

-- {"balance", "items", "week"}, or null while the shop is off. "week" tells how
-- many games of a kind have brought points this week, and how many can.
create function public.get_shop()
returns jsonb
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
  if not public.setting_on_for('shop_enabled', v_user_id) then
    return null;
  end if;
  perform public.award_shop_points(v_user_id);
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
               'max_machine', public.app_setting('shop_machine_per_week'))
        from public.period_bounds('week', now()) b
        left join public.shop_ledger l
          on l.user_id = v_user_id and l.game_at >= b.starts_at and l.game_at < b.ends_at),
    'items', (
      select coalesce(jsonb_agg(
               jsonb_build_object(
                 'code', i.code,
                 'kind', i.kind,
                 'price', i.price,
                 'is_owned', u.item_code is not null,
                 'is_used', coalesce(i.code in (s.celebration, s.challenge_card), false))
               order by i.sort_order, i.code), '[]'::jsonb)
        from public.shop_items i
        left join public.user_items u on u.user_id = v_user_id and u.item_code = i.code
        left join public.shop_looks s on s.user_id = v_user_id
       -- Something taken out of the shop stays with those who have it.
       where i.is_enabled or u.item_code is not null));
end;
$$;

-- Shows an owned item to others, or the plain one for null.
create function public.use_shop_item(p_kind text, p_code text)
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
  if p_kind is null or p_kind not in ('celebration', 'challenge_card')
     or (p_code is not null and not exists (
       select 1 from public.user_items u join public.shop_items i on i.code = u.item_code
        where u.user_id = v_user_id and i.code = p_code and i.kind = p_kind)) then
    raise exception 'invalid_item' using errcode = '22023';
  end if;
  insert into public.shop_looks (user_id) values (v_user_id) on conflict do nothing;
  update public.shop_looks
     set celebration = case when p_kind = 'celebration' then p_code else celebration end,
         challenge_card = case when p_kind = 'challenge_card' then p_code else challenge_card end
   where user_id = v_user_id;
end;
$$;

-- p_price is the price the user saw.
--
-- Returns {"status": "bought", "balance"} or {"status": "rejected", "reason"}
-- with not_found, price_changed ("price") or not_enough ("balance"). Buying what
-- the user already has costs nothing, so a repeated request is safe.
create function public.buy_shop_item(p_code text, p_price integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_item public.shop_items;
  v_balance integer;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not public.setting_on_for('shop_enabled', v_user_id) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;

  perform public.lock_shop_points(v_user_id);
  v_balance := public.shop_balance(v_user_id);
  if exists (select 1 from public.user_items where user_id = v_user_id and item_code = p_code) then
    return jsonb_build_object('status', 'bought', 'balance', v_balance);
  end if;
  select * into v_item from public.shop_items where code = p_code and is_enabled;
  if not found then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  if v_item.price is distinct from p_price then
    return jsonb_build_object('status', 'rejected', 'reason', 'price_changed', 'price', v_item.price);
  end if;
  if v_balance < v_item.price then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_enough', 'balance', v_balance);
  end if;

  perform public.post_shop_points(v_user_id, 'purchase', -v_item.price, v_item.code);
  insert into public.user_items (user_id, item_code) values (v_user_id, v_item.code);
  -- The latest is what the user wants to show.
  if v_item.kind in ('celebration', 'challenge_card') then
    perform public.use_shop_item(v_item.kind, v_item.code);
  end if;
  return jsonb_build_object('status', 'bought', 'balance', v_balance - v_item.price);
end;
$$;

-- ---------------------------------------------------------------------------
-- In a challenge
-- ---------------------------------------------------------------------------

-- What the two show each other. Null for a viewer who has no shop.
create function public.challenge_style(p_challenge public.challenges, p_viewer uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'card', (select s.challenge_card from public.shop_looks s where s.user_id = p_challenge.created_by),
    'celebration', (
      select s.celebration
        from public.challenge_participants p
        join public.shop_looks s on s.user_id = p.user_id
       where p.challenge_id = p_challenge.id and p.side = p_challenge.winner_side),
    'my_phrase', (
      select f.phrase from public.challenge_phrases f
       where f.challenge_id = p_challenge.id and f.user_id = p_viewer),
    'their_phrase', (
      select f.phrase from public.challenge_phrases f
       where f.challenge_id = p_challenge.id and f.user_id <> p_viewer))
   where public.setting_on_for('shop_enabled', p_viewer);
$$;

-- The same as before, with the style beside.
create or replace function public.get_challenge(p_challenge_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.challenge_to_json(c, auth.uid())
         || jsonb_build_object('style', public.challenge_style(c, auth.uid()))
    from public.challenges c where c.id = p_challenge_id;
$$;

-- "free_1" and "free_2" are for everybody, the others come with a pack:
-- "banter_3" is the third of phrases_banter. One to each finished challenge.
--
-- Returns {"status": "sent"} or {"status": "rejected", "reason"} with not_found,
-- not_owned or already_sent.
create function public.send_challenge_phrase(p_challenge_id uuid, p_phrase text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_challenge public.challenges;
  v_other uuid;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_phrase is null or p_phrase !~ '^(free_[12]|[a-z]+_[1-4])$'
     or p_phrase ~ '^free_[34]$' then
    raise exception 'invalid_phrase' using errcode = '22023';
  end if;
  select * into v_challenge from public.challenges where id = p_challenge_id;
  -- Null for somebody else's, and between blocked users.
  if not public.setting_on_for('shop_enabled', v_user_id)
     or v_challenge.status is distinct from 'finished'
     or public.challenge_to_json(v_challenge, v_user_id) is null then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  if p_phrase !~ '^free_' and not exists (
    select 1 from public.user_items
     where user_id = v_user_id and item_code = 'phrases_' || split_part(p_phrase, '_', 1)) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_owned');
  end if;

  insert into public.challenge_phrases (challenge_id, user_id, phrase)
  values (p_challenge_id, v_user_id, p_phrase)
  on conflict do nothing;
  if not found then
    return jsonb_build_object('status', 'rejected', 'reason', 'already_sent');
  end if;
  select user_id into v_other
    from public.challenge_participants where challenge_id = p_challenge_id and user_id <> v_user_id;
  if public.setting_on_for('shop_enabled', v_other) then
    perform public.add_challenge_event(v_other, 'phrase', p_challenge_id);
  end if;
  return jsonb_build_object('status', 'sent');
end;
$$;

-- A sentence can wait until the next visit.
drop trigger user_events_push on public.user_events;
create trigger user_events_push
  after insert on public.user_events
  for each row when (new.type = 'challenge' and new.code is distinct from 'phrase')
  execute function public.push_challenge();

-- ---------------------------------------------------------------------------
-- Privileges and schedule
-- ---------------------------------------------------------------------------
revoke all on function
  public.guard_shop_ledger_rewrite(),
  public.shop_balance(uuid),
  public.lock_shop_points(uuid),
  public.post_shop_points(uuid, text, integer, text, timestamptz),
  public.shop_limit_reached(uuid, text, timestamptz, uuid),
  public.award_shop_points(uuid),
  public.get_shop_reward(text, uuid),
  public.admin_adjust_shop_points(uuid, integer, text),
  public.get_shop(),
  public.use_shop_item(text, text),
  public.buy_shop_item(text, integer),
  public.challenge_style(public.challenges, uuid),
  public.send_challenge_phrase(uuid, text)
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_shop_reward(text, uuid),
  public.get_shop(),
  public.use_shop_item(text, text),
  public.buy_shop_item(text, integer),
  public.send_challenge_phrase(uuid, text)
  to authenticated;

-- After the games are closed.
select cron.schedule('award-shop-points', '4-59/5 * * * *', 'select public.award_shop_points()');
