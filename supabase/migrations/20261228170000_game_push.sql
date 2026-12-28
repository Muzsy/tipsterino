-- Notifications about the own game while the website is closed: a ticket is
-- settled, and one reminder a day of a game that closes soon. Both are asked for
-- separately in the settings. See docs/core_logic/push.md.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode) values
  ('game_push_enabled', 0, 0, 2,
   'Értesítés a saját játékról bezárt oldalnál (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);

alter table public.push_queue
  drop constraint push_queue_kind_check,
  add constraint push_queue_kind_check check (kind in (
    'message', 'friend_request', 'challenge', 'team_invitation', 'team_message', 'ticket', 'reminder'));

-- What the user asked for. No row: nothing.
create table public.push_preferences (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  tickets boolean not null default false,
  reminders boolean not null default false,
  -- At most one reminder a day, by the Hungarian calendar.
  last_reminder_day date
);

alter table public.push_preferences enable row level security;
revoke all on table public.push_preferences from public, anon, authenticated, service_role;

-- {"tickets", "reminders"}, or null while the feature is off.
create function public.get_push_preferences()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object('tickets', coalesce(p.tickets, false), 'reminders', coalesce(p.reminders, false))
    from (select auth.uid() as id) me
    left join public.push_preferences p on p.user_id = me.id
   where me.id is not null
     and public.app_setting('push_enabled') = 1
     and public.setting_on_for('game_push_enabled', me.id);
$$;

-- Null leaves a choice as it is.
create function public.set_push_preferences(p_tickets boolean default null, p_reminders boolean default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  insert into public.push_preferences as p (user_id, tickets, reminders)
  values (v_user_id, coalesce(p_tickets, false), coalesce(p_reminders, false))
  on conflict (user_id) do update
    set tickets = coalesce(p_tickets, p.tickets), reminders = coalesce(p_reminders, p.reminders);
end;
$$;

-- One for tickets settled together: the next only after the user has seen the
-- earlier ones, or an hour later. Must not stop the settlement.
create function public.push_ticket()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if public.setting_on_for('game_push_enabled', new.user_id)
     and exists (select 1 from public.push_preferences p where p.user_id = new.user_id and p.tickets)
     and not exists (
       select 1 from public.user_events e
        where e.user_id = new.user_id and e.type = 'ticket_settled' and e.read_at is null
          and e.created_at < new.created_at and e.created_at > new.created_at - interval '1 hour')
     and not exists (select 1 from public.push_queue q where q.user_id = new.user_id and q.kind = 'ticket') then
    perform public.queue_push(new.user_id, 'ticket', new.id);
  end if;
  return null;
exception when others then
  raise warning 'push_ticket failed: %', sqlerrm;
  return null;
end;
$$;

create trigger user_events_push_ticket
  after insert on public.user_events
  for each row when (new.type = 'ticket_settled' and new.read_at is null)
  execute function public.push_ticket();

-- What the user could still tip but has not: a round that closes within a day, or
-- the question of the day within three hours. Null when there is none.
create function public.due_reminder(p_user_id uuid, p_now timestamptz default now())
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select x.code
    from (
      select 1 as rank, 'team_match' as code
        from public.team_members m
        join public.team_match_sides s on s.team_id = m.team_id
        join public.team_rounds r on r.id = s.round_id
        cross join lateral (select public.team_round_closes_at(r.id) as at) c
       where m.user_id = p_user_id and m.left_at is null and r.finished_at is null
         and public.app_setting('teams_enabled') = 1
         and p_now >= c.at - interval '24 hours' and p_now < c.at
         and public.can_tip_for_team(r.id, m.team_id, p_user_id)
         and not exists (select 1 from public.team_entries e where e.round_id = r.id and e.user_id = p_user_id)
      union all
      select 2, 'machine'
        from public.machine_rounds r
        cross join lateral (select public.machine_round_closes_at(r.id) as at) c
       where r.finished_at is null
         and public.setting_on_for('machine_enabled', p_user_id)
         and p_now >= c.at - interval '24 hours' and p_now < c.at
         and not exists (select 1 from public.machine_entries e where e.round_id = r.id and e.user_id = p_user_id)
      union all
      select 3, 'daily_question'
        from public.daily_questions q
       where q.status = 'open'
         and public.setting_on_for('daily_question_enabled', p_user_id)
         and p_now >= q.closes_at - interval '3 hours' and p_now < q.closes_at
         and not exists (
           select 1 from public.daily_question_answers a where a.question_id = q.id and a.user_id = p_user_id)
    ) x
   order by x.rank
   limit 1;
$$;

-- Only in the daytime, from 9 to 21 by the Hungarian clock.
create function public.queue_reminders(p_now timestamptz default now())
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_day_start timestamptz := (select b.starts_at from public.period_bounds('day', p_now) b);
  v_today date := public.game_day(p_now);
  v_user_id uuid;
begin
  if public.app_setting('push_enabled') = 0
     or p_now < v_day_start + interval '9 hours' or p_now >= v_day_start + interval '21 hours' then
    return;
  end if;
  for v_user_id in
    select p.user_id
      from public.push_preferences p
     where p.reminders and p.last_reminder_day is distinct from v_today
       and public.setting_on_for('game_push_enabled', p.user_id)
       and exists (select 1 from public.push_subscriptions s where s.user_id = p.user_id)
       and public.due_reminder(p.user_id, p_now) is not null
  loop
    update public.push_preferences set last_reminder_day = v_today where user_id = v_user_id;
    perform public.queue_push(v_user_id, 'reminder', v_user_id);
  end loop;
end;
$$;

-- The same as before, with the last two kinds.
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

revoke all on function
  public.get_push_preferences(),
  public.set_push_preferences(boolean, boolean),
  public.push_ticket(),
  public.due_reminder(uuid, timestamptz),
  public.queue_reminders(timestamptz)
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_push_preferences(),
  public.set_push_preferences(boolean, boolean)
  to authenticated;

select cron.schedule('queue-reminders', '7-59/10 * * * *', 'select public.queue_reminders()');
