-- Own shirt: a user designs a football shirt, which is shown beside the avatar.
-- Contract is verified by supabase/sql_checks/shirts_checks.sql.
-- See docs/core_logic/shirts.md.
-- Hidden until own_shirt_enabled. Clients have no privilege on the table.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode)
values
  ('own_shirt_enabled', 0, 0, 2, 'Saját mez (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);

-- The app draws the shirt from these codes, and puts the nickname on it.
create table public.shirts (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  pattern text not null check (pattern in
    ('plain', 'stripes', 'hoops', 'halves', 'sash', 'checks', 'chevron', 'band', 'lightning', 'rays')),
  main_color text not null,
  pattern_color text not null,
  sleeve_color text not null,
  number smallint not null check (number between 1 and 99),
  updated_at timestamptz not null default now(),
  constraint shirts_colors_check check (
    array[main_color, pattern_color, sleeve_color] <@ array[
      'red', 'burgundy', 'orange', 'yellow', 'green', 'teal', 'sky', 'blue', 'purple', 'pink', 'white', 'black'])
);
alter table public.shirts enable row level security;
revoke all on table public.shirts from anon, authenticated;

-- Who may design a shirt: everybody for now. This is the only place to change when
-- it becomes part of the membership or of the shop. A shirt that is already there
-- stays, whatever this says.
create function public.can_design_shirt(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.setting_on_for('own_shirt_enabled', p_user_id);
$$;

create function public.shirt_to_json(p_shirt public.shirts)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select jsonb_build_object(
    'pattern', p_shirt.pattern,
    'main', p_shirt.main_color,
    'second', p_shirt.pattern_color,
    'sleeves', p_shirt.sleeve_color,
    'number', p_shirt.number);
$$;

-- By user id, for the players on the screen. Everybody sees them who sees the
-- avatar, so only blocked pairs are left out.
create function public.get_shirts(p_user_ids uuid[])
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_viewer uuid := auth.uid();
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
    select coalesce(jsonb_object_agg(s.user_id, public.shirt_to_json(s)), '{}')
      from public.shirts s
      -- The view leaves out blocked pairs.
      join public.public_profiles p on p.id = s.user_id
     where s.user_id = any (p_user_ids));
end;
$$;

-- For the designer: {"can_design", "shirt"}. Null while switched off.
create function public.get_my_shirt()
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
  if not public.setting_on_for('own_shirt_enabled', v_user) then
    return null;
  end if;
  return jsonb_build_object(
    'can_design', public.can_design_shirt(v_user),
    'shirt', (select public.shirt_to_json(s) from public.shirts s where s.user_id = v_user));
end;
$$;

-- Answers "saved" or "not_allowed". An unknown code is an error.
create function public.save_shirt(p_pattern text, p_main text, p_second text, p_sleeves text, p_number integer)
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
  return 'saved';
end;
$$;

-- Anybody may take the own shirt off, also without the right to design.
create function public.remove_shirt()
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
end;
$$;

revoke all on function
  public.can_design_shirt(uuid),
  public.shirt_to_json(public.shirts),
  public.get_shirts(uuid[]),
  public.get_my_shirt(),
  public.save_shirt(text, text, text, text, integer),
  public.remove_shirt()
  from public, anon, authenticated;
grant execute on function
  public.get_shirts(uuid[]),
  public.get_my_shirt(),
  public.save_shirt(text, text, text, text, integer),
  public.remove_shirt()
  to authenticated;
