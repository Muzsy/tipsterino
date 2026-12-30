-- The changing room: the own design can be left on the hanger without deleting it.
-- Contract is verified by supabase/sql_checks/shirts_checks.sql.
-- See docs/core_logic/changing_room.md.

-- False: the design is kept, but nobody sees it. A ready shirt is worn over it anyway.
alter table public.shirts add column is_worn boolean not null default true;

-- New: a design that is not worn is left out. A ready shirt still has its number.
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
      left join public.shop_looks l on l.user_id = p.id and (v_has_shop or l.shirt = 'shirt_og')
     where p.id = any (p_user_ids) and (s.is_worn or l.shirt is not null));
end;
$$;

-- New: "ready", the codes of the ready shirts that the user has, and "worn": "own",
-- one of those codes, or null.
create or replace function public.get_my_shirt()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_has_shop boolean := public.setting_on_for('shop_enabled', auth.uid());
begin
  if v_user is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not public.setting_on_for('own_shirt_enabled', v_user) then
    return null;
  end if;
  return jsonb_build_object(
    'can_design', public.can_design_shirt(v_user),
    'shirt', (select public.shirt_to_json(s) from public.shirts s where s.user_id = v_user),
    'worn', coalesce(
      (select l.shirt from public.shop_looks l
        where l.user_id = v_user and (v_has_shop or l.shirt = 'shirt_og')),
      (select 'own' from public.shirts s where s.user_id = v_user and s.is_worn)),
    'ready', (
      select coalesce(jsonb_agg(i.code order by i.sort_order, i.code), '[]'::jsonb)
        from public.user_items u
        join public.shop_items i on i.code = u.item_code and i.kind = 'shirt'
       where u.user_id = v_user and (v_has_shop or i.code = 'shirt_og')));
end;
$$;

-- Puts on "own", the design of the user, or a ready shirt by its code. Null: none.
-- Nothing is deleted.
create function public.wear_shirt(p_code text)
returns void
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
  if p_code is null or p_code = 'own' then
    update public.shirts set is_worn = p_code is not null where user_id = v_user;
    if p_code = 'own' and not found then
      raise exception 'invalid_item' using errcode = '22023';
    end if;
    update public.shop_looks set shirt = null where user_id = v_user;
    return;
  end if;
  -- Refuses one that the user does not have.
  perform public.use_shop_item('shirt', p_code);
  -- Taking the ready one off in the shop brings back the design, as before.
  update public.shirts set is_worn = true where user_id = v_user;
end;
$$;

-- New: a saved design is worn.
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
        number = excluded.number, is_worn = true, updated_at = now();
  -- The latest is what the user wants to show.
  update public.shop_looks set shirt = null where user_id = v_user;
  return 'saved';
end;
$$;

revoke all on function public.wear_shirt(text) from public, anon, authenticated;
grant execute on function public.wear_shirt(text) to authenticated;
