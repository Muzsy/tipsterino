-- The guide that walks a new player through the app, and two more first steps.
-- Contract is verified by supabase/sql_checks/guide_checks.sql and
-- supabase/sql_checks/first_steps_checks.sql. See docs/core_logic/guide.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('guide_enabled', 0, 0, 2,
   'Útmutató az új játékosoknak (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);

-- Players who finished the guide or skipped it.
create table public.guide_seen (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  seen_at timestamptz not null default now()
);

alter table public.guide_seen enable row level security;
revoke all on table public.guide_seen from public, anon, authenticated, service_role;

-- Whether the guide should start by itself. Only for those who registered after the
-- last change of the switch, so nobody who already plays gets it.
create function public.is_guide_due()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.setting_on_for('guide_enabled', auth.uid())
     and exists (
       select 1 from public.profiles p
        where p.id = auth.uid()
          and p.created_at > (
            select max(l.changed_at) from public.app_settings_log l
             where l.source_table = 'app_settings'
               and l.setting = 'guide_enabled' and l.field = 'value'))
     and not exists (select 1 from public.guide_seen g where g.user_id = auth.uid());
$$;

create function public.mark_guide_seen()
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.guide_seen (user_id)
  select auth.uid() where auth.uid() is not null
  on conflict do nothing;
$$;

revoke all on function public.is_guide_due(), public.mark_guide_seen()
  from public, anon, authenticated, service_role;
grant execute on function public.is_guide_due(), public.mark_guide_seen() to authenticated;

-- ---------------------------------------------------------------------------
-- First steps: the games with others come first
-- ---------------------------------------------------------------------------

alter table public.first_steps
  drop constraint first_steps_code_check,
  add constraint first_steps_code_check
    check (code in ('machine', 'friend', 'challenge', 'team', 'daily_question', 'ticket', 'push'));

insert into public.first_steps (code, sort_order, xp, requires_setting, title_hu, title_en) values
  ('machine', 1, 20, 'machine_enabled', 'Játssz egyet a gép ellen', 'Play a game against the machine'),
  ('team', 4, 20, 'teams_enabled', 'Lépj be egy csapatba, vagy alapíts egyet', 'Join a team or start one');

update public.first_steps s
   set sort_order = o.sort_order
  from (values ('friend', 2), ('challenge', 3), ('daily_question', 5), ('ticket', 6), ('push', 7))
       as o (code, sort_order)
 where s.code = o.code;

create or replace function public.first_step_done(p_code text, p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select case p_code
    when 'machine' then exists (
      select 1 from public.machine_entries e where e.user_id = p_user_id)
    when 'team' then exists (
      select 1 from public.team_members m where m.user_id = p_user_id)
    when 'ticket' then exists (
      select 1 from public.tickets k where k.user_id = p_user_id)
    when 'daily_question' then exists (
      select 1 from public.daily_question_answers a where a.user_id = p_user_id)
    when 'friend' then exists (
      select 1 from public.friends f
       where f.status = 'accepted' and p_user_id in (f.user_id, f.friend_id))
    when 'challenge' then exists (
      select 1 from public.challenge_participants c
       where c.user_id = p_user_id and c.joined_at is not null)
    when 'push' then exists (
      select 1 from public.push_subscriptions s where s.user_id = p_user_id)
  end;
$$;
