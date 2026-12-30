-- Small surprises that a player finds by poking a drawing. Contract is verified by
-- supabase/sql_checks/surprises_checks.sql. See docs/core_logic/surprises.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('surprises_enabled', 0, 0, 2,
   'Elrejtett meglepetések: kiskacsák a boltban, a robot titka, szövegek a kezdőlap képében (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);

-- How many times a player has found each of them.
create table public.surprises_found (
  user_id uuid not null references public.profiles (id) on delete cascade,
  code text not null check (code in ('ducks', 'robot')),
  times integer not null default 1,
  primary key (user_id, code)
);

alter table public.surprises_found enable row level security;
revoke all on table public.surprises_found from public, anon, authenticated, service_role;

-- Counts one more and returns how many that is, on any device. 0 when there is
-- nothing to find: it is switched off, or the app is newer than the server.
create function public.find_surprise(p_code text)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_times integer;
begin
  if auth.uid() is null
     or p_code is null
     or p_code not in ('ducks', 'robot')
     or not public.setting_on_for('surprises_enabled', auth.uid()) then
    return 0;
  end if;
  insert into public.surprises_found as f (user_id, code)
  values (auth.uid(), p_code)
  on conflict (user_id, code) do update set times = least(f.times + 1, 1000)
  returning f.times into v_times;
  return v_times;
end;
$$;

revoke all on function public.find_surprise(text) from public, anon, authenticated, service_role;
grant execute on function public.find_surprise(text) to authenticated;
