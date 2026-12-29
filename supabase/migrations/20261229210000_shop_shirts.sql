-- Ready shirts in the shop. The app draws them by their code. One is worn instead of
-- the own design, which stays. Contract is verified by
-- supabase/sql_checks/shirts_checks.sql. See docs/core_logic/shop.md.

alter table public.shop_items drop constraint shop_items_kind_check;
alter table public.shop_items add constraint shop_items_kind_check
  check (kind in ('emoji', 'celebration', 'challenge_card', 'team_crest', 'shirt'));

insert into public.shop_items (sort_order, kind, price, code) values
  (91, 'shirt', 20, 'shirt_tiger'),
  (92, 'shirt', 20, 'shirt_galaxy'),
  (93, 'shirt', 20, 'shirt_flames'),
  (94, 'shirt', 20, 'shirt_retro'),
  (95, 'shirt', 20, 'shirt_ice'),
  (96, 'shirt', 20, 'shirt_nineties');

-- Null: the own design, if there is one.
alter table public.shop_looks
  add column shirt text,
  add foreign key (user_id, shirt) references public.user_items (user_id, item_code) on delete cascade;

-- New: shirts, while they can be seen at all. Emoji cannot be put on.
create or replace function public.get_shop()
returns jsonb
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
  if not public.setting_on_for('shop_enabled', v_user_id) then
    return null;
  end if;
  perform public.award_shop_points(v_user_id);
  v_me := public.shop_team(v_user_id);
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
                 'is_owned', u.item_code is not null or o.item_code is not null,
                 'is_used', coalesce(i.code in (s.celebration, s.challenge_card, s.shirt, t.crest), false),
                 -- Only the captain changes what the team shows.
                 'can_use', i.kind <> 'emoji' and (i.kind <> 'team_crest' or v_me.is_captain))
               order by i.sort_order, i.code), '[]'::jsonb)
        from public.shop_items i
        left join public.user_items u on u.user_id = v_user_id and u.item_code = i.code
        left join public.shop_looks s on s.user_id = v_user_id
        left join public.teams t on t.id = v_me.team_id
        left join public.team_items o on o.team_id = v_me.team_id and o.item_code = i.code
       -- Something taken out of the shop stays with those who have it.
       where (i.is_enabled or u.item_code is not null or o.item_code is not null)
         and (i.kind <> 'team_crest' or v_me.team_id is not null)
         and (i.kind <> 'shirt' or public.setting_on_for('own_shirt_enabled', v_user_id))));
end;
$$;

-- New: shirts.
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
  if p_kind is null or p_kind not in ('celebration', 'challenge_card', 'shirt')
     or (p_code is not null and not exists (
       select 1 from public.user_items u join public.shop_items i on i.code = u.item_code
        where u.user_id = v_user_id and i.code = p_code and i.kind = p_kind)) then
    raise exception 'invalid_item' using errcode = '22023';
  end if;
  insert into public.shop_looks (user_id) values (v_user_id) on conflict do nothing;
  update public.shop_looks
     set celebration = case when p_kind = 'celebration' then p_code else celebration end,
         challenge_card = case when p_kind = 'challenge_card' then p_code else challenge_card end,
         shirt = case when p_kind = 'shirt' then p_code else shirt end
   where user_id = v_user_id;
end;
$$;

-- New: shirts.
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
  if v_item.is_enabled is not true or (v_item.kind = 'team_crest' and v_me.team_id is null)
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
  if v_item.kind in ('celebration', 'challenge_card', 'shirt') then
    perform public.use_shop_item(v_item.kind, v_item.code);
  end if;
  return jsonb_build_object('status', 'bought', 'balance', v_balance - v_item.price);
end;
$$;

-- New: a shirt of the shop as {"product", "number"}. The number is of the own design,
-- null without one.
create or replace function public.get_shirts(p_user_ids uuid[])
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_viewer uuid := auth.uid();
  v_has_shop boolean := public.setting_on_for('shop_enabled', auth.uid());
begin
  if v_viewer is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if cardinality(p_user_ids) > 200 then
    raise exception 'too_many' using errcode = '22023';
  end if;
  if not public.setting_on_for('own_shirt_enabled', v_viewer) then
    return '{}';
  end if;
  return (
    select coalesce(jsonb_object_agg(p.id, case
             when l.shirt is null then public.shirt_to_json(s)
             else jsonb_build_object('product', l.shirt, 'number', s.number) end), '{}')
      -- The view leaves out blocked pairs.
      from public.public_profiles p
      left join public.shirts s on s.user_id = p.id
      -- Things of the shop are only for those who have a shop.
      left join public.shop_looks l on l.user_id = p.id and v_has_shop
     where p.id = any (p_user_ids) and (s.user_id is not null or l.shirt is not null));
end;
$$;

-- New: takes off the shirt of the shop.
create or replace function public.save_shirt(p_pattern text, p_main text, p_second text, p_sleeves text, p_number integer)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
begin
  if v_user is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.can_design_shirt(v_user) is not true then
    return 'not_allowed';
  end if;
  insert into public.shirts (user_id, pattern, main_color, pattern_color, sleeve_color, number)
  values (v_user, p_pattern, p_main, p_second, p_sleeves, p_number)
  on conflict (user_id) do update
    set pattern = excluded.pattern, main_color = excluded.main_color,
        pattern_color = excluded.pattern_color, sleeve_color = excluded.sleeve_color,
        number = excluded.number, updated_at = now();
  -- The latest is what the user wants to show.
  update public.shop_looks set shirt = null where user_id = v_user;
  return 'saved';
end;
$$;

-- New: takes off the shirt of the shop too.
create or replace function public.remove_shirt()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  delete from public.shirts where user_id = auth.uid();
  update public.shop_looks set shirt = null where user_id = auth.uid();
end;
$$;
