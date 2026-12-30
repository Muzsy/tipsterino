-- Tells a player once that organising a cup is a perk of the beta. Contract is
-- verified by supabase/sql_checks/beta_perk_notice_checks.sql. See
-- docs/core_logic/cups.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('beta_perk_notice_enabled', 0, 0, 2,
   'Egyszeri jelzés, hogy a kupaindítás a bétában ingyenes, később a klubtagság része (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);

create table public.beta_perk_notice_seen (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  seen_at timestamptz not null default now()
);

alter table public.beta_perk_notice_seen enable row level security;
revoke all on table public.beta_perk_notice_seen from public, anon, authenticated, service_role;

-- Whether to show it now. True only once for a user, on any device, and never to
-- somebody for whom the membership is already on sale.
create function public.take_beta_perk_notice()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null
     or not public.setting_on_for('beta_perk_notice_enabled', auth.uid())
     or public.setting_on_for('membership_enabled', auth.uid()) then
    return false;
  end if;
  insert into public.beta_perk_notice_seen (user_id) values (auth.uid()) on conflict do nothing;
  return found;
end;
$$;

revoke all on function public.take_beta_perk_notice() from public, anon, authenticated, service_role;
grant execute on function public.take_beta_perk_notice() to authenticated;
