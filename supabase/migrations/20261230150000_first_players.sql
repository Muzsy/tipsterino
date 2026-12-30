-- The shirt and the badge of the first players. Nobody can buy them. Contract is
-- verified by supabase/sql_checks/first_players_checks.sql. See
-- docs/core_logic/first_players.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('first_players_enabled', 0, 0, 2,
   'Az Őskacsa mez és jelvény kiosztása az első tipp után (0 = lezárva, akinek már van, annál marad; 1 = nyitva, 2 = csak a tesztelőknek)', true);
insert into public.app_settings (key, value, min_value, max_value, description) values
  ('first_players_max', 1000, 0, 1000000,
   'Legfeljebb ennyi játékos kaphatja meg az Őskacsát. A kiosztás ennél magától leáll.');

-- Owned like the other shirts of the shop, but never sold.
insert into public.shop_items (sort_order, kind, price, code, is_enabled) values
  (90, 'shirt', 1, 'shirt_og', false);
alter table public.shop_items add constraint shop_items_og_not_sold
  check (code <> 'shirt_og' or not is_enabled);

create table public.first_players (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  -- Null until the player has found it: nobody sees the shirt and the badge before.
  opened_at timestamptz
);

alter table public.first_players enable row level security;
revoke all on table public.first_players from public, anon, authenticated, service_role;

-- Whether the user has ever tipped in any of the games.
create function public.has_tipped(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.tickets where user_id = p_user_id)
      or exists (select 1 from public.challenge_participants p
                   join public.challenge_tips t on t.challenge_id = p.challenge_id and t.user_id = p.user_id
                  where p.user_id = p_user_id)
      or exists (select 1 from public.machine_entries where user_id = p_user_id)
      or exists (select 1 from public.team_entries where user_id = p_user_id)
      or exists (select 1 from public.cup_entries where user_id = p_user_id);
$$;

-- Gives it to one player who has tipped, while there is any left. The caller has
-- checked the switch.
create function public.add_first_player(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.first_players where user_id = p_user_id)
     or not public.has_tipped(p_user_id) then
    return;
  end if;
  -- One at a time, so that there are never more than allowed.
  perform pg_advisory_xact_lock(hashtext('first_players'));
  if (select count(*) from public.first_players) >= public.app_setting('first_players_max') then
    return;
  end if;
  insert into public.first_players (user_id) values (p_user_id) on conflict do nothing;
end;
$$;

-- Whoever tipped while it was open gets it, even if they have not been back since.
create function public.close_first_players()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid;
begin
  for v_user_id in
    select p.id from public.profiles p
     where (old.value = 1 or public.is_tester(p.id))
       and not exists (select 1 from public.first_players f where f.user_id = p.id)
     order by p.created_at, p.id
  loop
    perform public.add_first_player(v_user_id);
  end loop;
  return null;
end;
$$;

create trigger close_first_players
  after update of value on public.app_settings
  for each row when (new.key = 'first_players_enabled' and old.value <> 0 and new.value = 0)
  execute function public.close_first_players();

-- Gives it to the caller if it is due. Null without it, otherwise {"is_new"}.
create function public.get_my_first_player()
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
  if public.setting_on_for('first_players_enabled', v_user_id) then
    perform public.add_first_player(v_user_id);
  end if;
  return (select jsonb_build_object('is_new', f.opened_at is null)
            from public.first_players f where f.user_id = v_user_id);
end;
$$;

-- The player has found it: hands over the shirt, and puts it on with p_wear.
create function public.open_first_player(p_wear boolean)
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
  update public.first_players set opened_at = coalesce(opened_at, now()) where user_id = v_user_id;
  if not found then
    raise exception 'invalid_item' using errcode = '22023';
  end if;
  insert into public.user_items (user_id, item_code) values (v_user_id, 'shirt_og') on conflict do nothing;
  if p_wear then
    perform public.use_shop_item('shirt', 'shirt_og');
  end if;
end;
$$;

-- Whether the badge is on the profile of a user.
create function public.is_first_player(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.first_players where user_id = p_user_id and opened_at is not null)
     and auth.uid() is not null
     -- The view leaves out blocked pairs.
     and (p_user_id = auth.uid() or exists (select 1 from public.public_profiles p where p.id = p_user_id));
$$;

-- New: this shirt is seen without a shop too.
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
     where p.id = any (p_user_ids) and (s.user_id is not null or l.shirt is not null));
end;
$$;

revoke all on function public.has_tipped(uuid) from public, anon, authenticated, service_role;
revoke all on function public.add_first_player(uuid) from public, anon, authenticated, service_role;
revoke all on function public.close_first_players() from public, anon, authenticated, service_role;
revoke all on function public.get_my_first_player() from public, anon, authenticated, service_role;
revoke all on function public.open_first_player(boolean) from public, anon, authenticated, service_role;
revoke all on function public.is_first_player(uuid) from public, anon, authenticated, service_role;
grant execute on function public.get_my_first_player() to authenticated;
grant execute on function public.open_first_player(boolean) to authenticated;
grant execute on function public.is_first_player(uuid) to authenticated;
