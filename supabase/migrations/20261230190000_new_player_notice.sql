-- Tells the admins when a new player has confirmed their email address: a row in
-- their notifications, and a push to the browsers where they asked for one.
-- Contract is verified by supabase/sql_checks/new_player_notice_checks.sql.
-- See docs/core_logic/admin.md.

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('new_player_notice_enabled', 1, 0, 1, 'Értesítés az adminoknak új regisztrációról (0 = ki, 1 = be)');

-- Whatever goes wrong here, the registration goes on.
create function public.tell_admins_of_new_player()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if public.app_setting('new_player_notice_enabled') = 1 then
    insert into public.user_events (user_id, type, payload)
    select s.user_id, 'new_player', jsonb_build_object('user_id', p.id, 'nickname', p.nickname)
      from public.staff s
      join public.profiles p on p.id = new.id
     where s.role = 'admin' and s.user_id <> new.id;
  end if;
  return null;
exception when others then
  raise warning 'the admins were not told of %: % (%)', new.id, sqlerrm, sqlstate;
  return null;
end;
$$;

-- Runs after create_profile_on_signup_trigger: triggers fire in the order of
-- their names, and the event needs the profile.
create trigger tell_admins_of_confirmed_signup
  after insert on auth.users
  for each row when (new.email_confirmed_at is not null)
  execute function public.tell_admins_of_new_player();

create trigger tell_admins_of_email_confirmation
  after update on auth.users
  for each row when (old.email_confirmed_at is null and new.email_confirmed_at is not null)
  execute function public.tell_admins_of_new_player();

-- The name of a player must not outlive the account.
create index user_events_new_player_idx
  on public.user_events ((payload ->> 'user_id')) where type = 'new_player';

create function public.forget_new_player()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.user_events
   where type = 'new_player' and payload ->> 'user_id' = old.id::text;
  return null;
end;
$$;

create trigger profiles_forget_new_player
  after delete on public.profiles
  for each row execute function public.forget_new_player();

-- ---------------------------------------------------------------------------
-- Push
-- ---------------------------------------------------------------------------
alter table public.push_queue
  drop constraint push_queue_kind_check,
  add constraint push_queue_kind_check check (kind in (
    'message', 'friend_request', 'challenge', 'team_invitation', 'team_message', 'ticket', 'reminder',
    'new_player'));

-- On a busy day not one for each player: the next only after the admin has seen
-- the earlier ones, or an hour after the last one that was sent.
create function public.push_new_player()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.user_events e
     where e.user_id = new.user_id and e.type = 'new_player' and e.read_at is null
       and e.id <> new.id and e.payload ? 'pushed'
       and e.created_at > new.created_at - interval '1 hour') then
    update public.user_events set payload = payload || '{"pushed": true}' where id = new.id;
    perform public.queue_push(new.user_id, 'new_player', new.id);
  end if;
  return null;
end;
$$;

create trigger user_events_push_new_player
  after insert on public.user_events
  for each row when (new.type = 'new_player')
  execute function public.push_new_player();

-- The same as before, with the last kind.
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
      union all
      select c.id, c.user_id, c.kind, null, null, null, (e.payload ->> 'user_id')::uuid, null
        from claimed c join public.user_events e on e.id = c.ref_id
       where c.kind = 'new_player' and e.read_at is null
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
  public.tell_admins_of_new_player(),
  public.forget_new_player(),
  public.push_new_player()
  from public, anon, authenticated, service_role;
