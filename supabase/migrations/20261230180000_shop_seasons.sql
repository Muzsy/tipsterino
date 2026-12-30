-- Things that are sold only in a part of the year, hats for the avatar, and more to
-- choose from. Contract is verified by supabase/sql_checks/shop_seasons_checks.sql.
-- See docs/core_logic/shop.md.

-- ---------------------------------------------------------------------------
-- Collections that come back every year
-- ---------------------------------------------------------------------------
create table public.shop_seasons (
  code text primary key check (code ~ '^[a-z0-9_]{3,40}$'),
  -- The days of the first time, the last one included. The same days return each year.
  starts_on date not null,
  ends_on date not null,
  is_enabled boolean not null default true,
  check (ends_on >= starts_on and ends_on < starts_on + 300)
);
alter table public.shop_seasons enable row level security;
revoke all on public.shop_seasons from public, anon, authenticated, service_role;

create trigger shop_seasons_log_change
  after insert or update or delete on public.shop_seasons
  for each row execute function public.log_setting_change();

insert into public.shop_seasons (code, starts_on, ends_on) values
  ('snow', '2027-01-08', '2027-01-31'),
  ('carnival', '2027-02-01', '2027-02-28'),
  ('finals', '2027-05-10', '2027-06-06'),
  ('halloween', '2027-10-04', '2027-11-01');

-- The days of each collection around p_at: the running one and the next ones.
create function public.shop_season_days(p_at timestamptz)
returns table (code text, starts_on date, ends_on date, is_running boolean)
language sql
stable
set search_path = ''
as $$
  select s.code, d.starts_on, d.ends_on, d.starts_on <= t.today
    from (select (p_at at time zone 'Europe/Budapest')::date as today) t
    cross join public.shop_seasons s
    -- One that runs over the new year began last year.
    cross join lateral generate_series(
      greatest(0, extract(year from t.today)::integer - extract(year from s.starts_on)::integer - 1),
      greatest(0, extract(year from t.today)::integer - extract(year from s.starts_on)::integer + 1)) y
    cross join lateral (
      select (s.starts_on + make_interval(years => y))::date as starts_on,
             (s.ends_on + make_interval(years => y))::date as ends_on) d
   where s.is_enabled and d.ends_on >= t.today;
$$;
revoke all on function public.shop_season_days(timestamptz) from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Things
-- ---------------------------------------------------------------------------
alter table public.shop_items drop constraint shop_items_kind_check;
alter table public.shop_items add constraint shop_items_kind_check
  check (kind in ('emoji', 'celebration', 'challenge_card', 'team_crest', 'shirt', 'hat'));

alter table public.shop_items
  -- Null: sold all year.
  add column season text references public.shop_seasons (code),
  -- Until this day it is among the new ones.
  add column new_until date;

insert into public.shop_items (sort_order, kind, price, code, season, new_until) values
  (4, 'emoji', 10, 'emoji_duck', null, '2027-02-28'),
  (14, 'celebration', 10, 'celebration_ducks', null, '2027-02-28'),
  (15, 'celebration', 10, 'celebration_wave', null, '2027-02-28'),
  (25, 'challenge_card', 10, 'card_rain', null, '2027-02-28'),
  (26, 'challenge_card', 10, 'card_street', null, '2027-02-28'),
  (97, 'shirt', 20, 'shirt_ducky', null, '2027-02-28'),
  (98, 'shirt', 20, 'shirt_melon', null, '2027-02-28'),
  (99, 'shirt', 20, 'shirt_neon', null, '2027-02-28'),
  (111, 'hat', 10, 'hat_cap', null, '2027-02-28'),
  (112, 'hat', 10, 'hat_viking', null, '2027-02-28'),
  (113, 'hat', 10, 'hat_propeller', null, '2027-02-28'),
  (114, 'hat', 10, 'hat_crown', null, '2027-02-28'),
  (115, 'hat', 10, 'hat_cowboy', null, '2027-02-28'),
  (116, 'hat', 10, 'hat_chef', null, '2027-02-28'),
  (201, 'shirt', 20, 'shirt_knit', 'snow', null),
  (202, 'hat', 10, 'hat_bobble', 'snow', null),
  (203, 'challenge_card', 10, 'card_snow', 'snow', null),
  (204, 'celebration', 10, 'celebration_snowballs', 'snow', null),
  (211, 'shirt', 20, 'shirt_harlequin', 'carnival', null),
  (212, 'hat', 10, 'hat_jester', 'carnival', null),
  (213, 'challenge_card', 10, 'card_carnival', 'carnival', null),
  (214, 'celebration', 10, 'celebration_pinata', 'carnival', null),
  (221, 'shirt', 20, 'shirt_gold', 'finals', null),
  (222, 'hat', 10, 'hat_laurel', 'finals', null),
  (223, 'challenge_card', 10, 'card_podium', 'finals', null),
  (224, 'celebration', 10, 'celebration_trophy', 'finals', null),
  (231, 'shirt', 20, 'shirt_bones', 'halloween', null),
  (232, 'hat', 10, 'hat_witch', 'halloween', null),
  (233, 'challenge_card', 10, 'card_spooky', 'halloween', null),
  (234, 'celebration', 10, 'celebration_pumpkin', 'halloween', null);

alter table public.shop_looks
  add column hat text,
  add foreign key (user_id, hat) references public.user_items (user_id, item_code) on delete cascade;

-- New: hats, the running collection and the next one, and whether a thing is sold now.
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
               'max_machine', public.app_setting('shop_machine_per_week'))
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

-- New: hats.
create or replace function public.use_shop_item(p_kind text, p_code text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_me public.team_members;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_kind = 'team_crest' then
    v_me := public.shop_team(v_user_id);
    if v_me.is_captain is not true
       or (p_code is not null and not exists (
         select 1 from public.team_items where team_id = v_me.team_id and item_code = p_code)) then
      raise exception 'invalid_item' using errcode = '22023';
    end if;
    update public.teams set crest = p_code where id = v_me.team_id;
    return;
  end if;
  if p_kind is null or p_kind not in ('celebration', 'challenge_card', 'shirt', 'hat')
     or (p_code is not null and not exists (
       select 1 from public.user_items u join public.shop_items i on i.code = u.item_code
        where u.user_id = v_user_id and i.code = p_code and i.kind = p_kind)) then
    raise exception 'invalid_item' using errcode = '22023';
  end if;
  insert into public.shop_looks (user_id) values (v_user_id) on conflict do nothing;
  update public.shop_looks
     set celebration = case when p_kind = 'celebration' then p_code else celebration end,
         challenge_card = case when p_kind = 'challenge_card' then p_code else challenge_card end,
         shirt = case when p_kind = 'shirt' then p_code else shirt end,
         hat = case when p_kind = 'hat' then p_code else hat end
   where user_id = v_user_id;
end;
$$;

-- New: hats; the things of a collection only while it runs.
create or replace function public.buy_shop_item(p_code text, p_price integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_item public.shop_items;
  v_me public.team_members;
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
  select * into v_item from public.shop_items where code = p_code;
  if v_item.kind = 'team_crest' then
    v_me := public.shop_team(v_user_id);
    -- Two members cannot pay for the same crest.
    perform 1 from public.teams where id = v_me.team_id for update;
    if exists (select 1 from public.team_items where team_id = v_me.team_id and item_code = p_code) then
      return jsonb_build_object('status', 'bought', 'balance', v_balance);
    end if;
  end if;
  if v_item.is_enabled is not true
     or (v_item.season is not null and v_item.season is distinct from (
       select d.code from public.shop_season_days(now()) d where d.is_running
        order by d.starts_on desc, d.code limit 1))
     or (v_item.kind = 'team_crest' and v_me.team_id is null)
     or (v_item.kind = 'shirt' and not public.setting_on_for('own_shirt_enabled', v_user_id)) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  if v_item.price is distinct from p_price then
    return jsonb_build_object('status', 'rejected', 'reason', 'price_changed', 'price', v_item.price);
  end if;
  if v_balance < v_item.price then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_enough', 'balance', v_balance);
  end if;

  if v_item.kind = 'team_crest' then
    perform public.post_shop_points(v_user_id, 'purchase', -v_item.price, v_item.code || ':' || v_me.team_id);
    insert into public.team_items (team_id, item_code, bought_by) values (v_me.team_id, v_item.code, v_user_id);
    -- The captain can change it later.
    update public.teams set crest = v_item.code
     where id = v_me.team_id and (crest is null or v_me.is_captain);
    return jsonb_build_object('status', 'bought', 'balance', v_balance - v_item.price);
  end if;

  perform public.post_shop_points(v_user_id, 'purchase', -v_item.price, v_item.code);
  insert into public.user_items (user_id, item_code) values (v_user_id, v_item.code);
  -- The latest is what the user wants to show.
  if v_item.kind in ('celebration', 'challenge_card', 'shirt', 'hat') then
    perform public.use_shop_item(v_item.kind, v_item.code);
  end if;
  return jsonb_build_object('status', 'bought', 'balance', v_balance - v_item.price);
end;
$$;

-- The hats that the given players wear, by their id. Like get_shirts.
create function public.get_hats(p_user_ids uuid[])
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if cardinality(p_user_ids) > 200 then
    raise exception 'too_many' using errcode = '22023';
  end if;
  -- Things of the shop are only for those who have a shop.
  if not public.setting_on_for('shop_enabled', auth.uid()) then
    return '{}';
  end if;
  return (
    select coalesce(jsonb_object_agg(p.id, l.hat), '{}')
      -- The view leaves out blocked pairs.
      from public.public_profiles p
      join public.shop_looks l on l.user_id = p.id
     where p.id = any (p_user_ids) and l.hat is not null);
end;
$$;

-- For the changing room: the hats that the user has, and the worn one or null.
-- Null without a shop.
create function public.get_my_hats()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not public.setting_on_for('shop_enabled', v_user) then
    return null;
  end if;
  return jsonb_build_object(
    'worn', (select l.hat from public.shop_looks l where l.user_id = v_user),
    'owned', (
      select coalesce(jsonb_agg(i.code order by i.sort_order, i.code), '[]'::jsonb)
        from public.user_items u
        join public.shop_items i on i.code = u.item_code and i.kind = 'hat'
       where u.user_id = v_user));
end;
$$;

revoke all on function public.get_hats(uuid[]) from public, anon, authenticated, service_role;
revoke all on function public.get_my_hats() from public, anon, authenticated, service_role;
grant execute on function public.get_hats(uuid[]) to authenticated;
grant execute on function public.get_my_hats() to authenticated;
