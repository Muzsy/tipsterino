-- Notifications of the browser while the website is closed (Web Push).
-- Contract is verified by supabase/sql_checks/push_checks.sql.
-- See docs/core_logic/push.md.
--
-- What other players do puts a row in push_queue, which starts the Edge Function
-- "send-push". That waits a few seconds, takes the rows with claim_pushes(), and
-- sends what the user has not seen on an open page meanwhile. Clients have no
-- privilege on the tables.
--
-- Switched off until the privacy notice covers it (push_enabled).

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('push_enabled', 0, 0, 1, 'Értesítés bezárt oldalnál is, a böngészőben (0 = ki, 1 = be)');

create table public.push_subscriptions (
  -- The address the browser got from the server of its maker, one per browser.
  endpoint text primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- The keys of the browser: only it can read what is sent.
  p256dh text not null,
  auth text not null,
  locale text not null,
  created_at timestamptz not null default now()
);

create index push_subscriptions_user_idx on public.push_subscriptions (user_id, created_at);

create table public.push_queue (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  kind text not null check (kind in ('message', 'friend_request', 'challenge', 'team_invitation', 'team_message')),
  -- The row it is about: of messages, user_events, team_invitations or
  -- team_messages, for a friend request the user who sent it.
  ref_id uuid not null,
  created_at timestamptz not null default clock_timestamp()
);

create index push_queue_user_idx on public.push_queue (user_id);

alter table public.push_subscriptions enable row level security;
alter table public.push_queue enable row level security;
revoke all on table public.push_subscriptions, public.push_queue
  from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Subscribing
-- ---------------------------------------------------------------------------

-- What a browser needs to subscribe: null while the feature is off.
create function public.push_public_key()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select s.decrypted_secret
    from vault.decrypted_secrets s
   where s.name = 'push_public_key' and public.app_setting('push_enabled') = 1;
$$;

-- Takes the browser over from another user who was signed in on it before.
create function public.save_push_subscription(p_endpoint text, p_p256dh text, p_auth text, p_locale text)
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
  if public.app_setting('push_enabled') = 0 then
    raise exception 'push_disabled' using errcode = '55000';
  end if;
  -- The server sends requests to this address, so it has to be one of the
  -- browser makers: Google, Mozilla, Apple or Microsoft.
  if p_endpoint is null or length(p_endpoint) > 1000
     or p_endpoint !~ '^https://(fcm\.googleapis\.com|([a-z0-9-]+\.)*(push\.services\.mozilla\.com|push\.apple\.com|notify\.windows\.com))/[!-~]+$'
     or p_p256dh is null or p_p256dh !~ '^[A-Za-z0-9_-]{87}$'
     or p_auth is null or p_auth !~ '^[A-Za-z0-9_-]{22}$'
     or p_locale is null or p_locale !~ '^[a-z]{2}$' then
    raise exception 'invalid_subscription' using errcode = '22023';
  end if;
  insert into public.push_subscriptions as s (endpoint, user_id, p256dh, auth, locale)
  values (p_endpoint, v_user_id, p_p256dh, p_auth, p_locale)
  on conflict (endpoint) do update
    set user_id = excluded.user_id, p256dh = excluded.p256dh, auth = excluded.auth,
        locale = excluded.locale, created_at = now();
  -- Nobody uses more browsers. Old ones may never tell that they are gone.
  delete from public.push_subscriptions
   where user_id = v_user_id
     and endpoint not in (
       select s.endpoint from public.push_subscriptions s
        where s.user_id = v_user_id
        order by s.created_at desc, s.endpoint = p_endpoint desc
        limit 10);
end;
$$;

-- Whether this browser is subscribed for the caller. Also tells the language the
-- app is used in now.
create function public.check_push_subscription(p_endpoint text, p_locale text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.push_subscriptions
     set locale = case when p_locale ~ '^[a-z]{2}$' then p_locale else locale end
   where endpoint = p_endpoint and user_id = auth.uid();
  return found;
end;
$$;

create function public.delete_push_subscription(p_endpoint text)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.push_subscriptions where endpoint = p_endpoint and user_id = auth.uid();
$$;

-- ---------------------------------------------------------------------------
-- What to tell
-- ---------------------------------------------------------------------------

-- For the triggers below. Only for users with a subscribed browser. A failure
-- here must not stop the message or the challenge itself.
create function public.queue_push(p_user_id uuid, p_kind text, p_ref_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if public.app_setting('push_enabled') = 1
     and exists (select 1 from public.push_subscriptions where user_id = p_user_id) then
    insert into public.push_queue (user_id, kind, ref_id) values (p_user_id, p_kind, p_ref_id);
  end if;
exception when others then
  raise warning 'queue_push failed: %', sqlerrm;
end;
$$;

-- One for a conversation, not one for each message: the next only after the user
-- has read the earlier ones, or an hour later.
create function public.push_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if public.app_setting('push_enabled') = 0 then
    return null;
  end if;
  if not exists (
    select 1 from public.messages m
     where m.receiver_id = new.receiver_id and m.sender_id = new.sender_id
       and m.read_at is null and m.id <> new.id
       and m.created_at > new.created_at - interval '1 hour') then
    perform public.queue_push(new.receiver_id, 'message', new.id);
  end if;
  return null;
end;
$$;

create trigger messages_push
  after insert on public.messages
  for each row when (new.read_at is null)
  execute function public.push_message();

create function public.push_friend_request()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.queue_push(new.friend_id, 'friend_request', new.user_id);
  return null;
end;
$$;

create trigger friends_push
  after insert on public.friends
  for each row when (new.status = 'pending')
  execute function public.push_friend_request();

create function public.push_challenge()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.queue_push(new.user_id, 'challenge', new.id);
  return null;
end;
$$;

create trigger user_events_push
  after insert on public.user_events
  for each row when (new.type = 'challenge')
  execute function public.push_challenge();

create function public.push_team_invitation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.queue_push(new.invitee_id, 'team_invitation', new.id);
  return null;
end;
$$;

-- An old invitation can start again, see invite_to_team().
create trigger team_invitations_push
  after insert or update of created_at on public.team_invitations
  for each row execute function public.push_team_invitation();

-- What the members wrote, with the same restraint as for messages.
create function public.push_team_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if public.app_setting('push_enabled') = 0 or public.app_setting('teams_enabled') = 0 then
    return null;
  end if;
  perform public.queue_push(m.user_id, 'team_message', new.id)
     from public.team_members m
    where m.team_id = new.team_id and m.left_at is null and m.user_id <> new.user_id
      and m.chat_read_seq < new.seq
      and not exists (
        select 1 from public.blocks b
         where (b.blocker_id = m.user_id and b.blocked_id = new.user_id)
            or (b.blocker_id = new.user_id and b.blocked_id = m.user_id))
      and not exists (
        select 1 from public.team_messages x
         where x.team_id = new.team_id and x.kind = 'user' and x.deleted_at is null
           and x.seq > m.chat_read_seq and x.seq < new.seq and x.user_id <> m.user_id
           and x.created_at >= m.joined_at
           and x.created_at > new.created_at - interval '1 hour');
  return null;
end;
$$;

create trigger team_messages_push
  after insert on public.team_messages
  for each row when (new.kind = 'user')
  execute function public.push_team_message();

-- ---------------------------------------------------------------------------
-- Sending
-- ---------------------------------------------------------------------------

-- Starts the Edge Function. Null while the Vault settings are missing.
create function public.trigger_push()
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_url text;
  v_secret text;
begin
  select decrypted_secret into v_url from vault.decrypted_secrets where name = 'send_push_url';
  select decrypted_secret into v_secret from vault.decrypted_secrets where name = 'send_push_secret';
  if v_url is null or v_secret is null then
    return null;
  end if;
  return net.http_post(
    url := v_url,
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-push-secret', v_secret),
    body := '{}'::jsonb,
    timeout_milliseconds := 60000);
end;
$$;

create function public.start_push()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- The run that an earlier row has just started takes this one too.
  if not exists (
    select 1 from public.push_queue q
     where q.created_at > clock_timestamp() - interval '3 seconds'
       and q.id not in (select id from added)) then
    perform public.trigger_push();
  end if;
  return null;
exception when others then
  raise warning 'start_push failed: %', sqlerrm;
  return null;
end;
$$;

create trigger push_queue_start
  after insert on public.push_queue
  referencing new table as added
  for each statement execute function public.start_push();

-- For what an earlier run missed. What is an hour old is no news any more.
create function public.retry_push()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.push_queue where created_at < now() - interval '1 hour';
  if exists (select 1 from public.push_queue where created_at < now() - interval '20 seconds') then
    perform public.trigger_push();
  end if;
end;
$$;

-- Takes the waiting rows out of the queue, so nothing is sent twice. Gives those
-- the user has not seen or answered yet, each with the browsers of the user:
--   {"kind", "id", "code", "xp", "nickname", "team_name", "subscriptions": [...]}
-- id is what the notification opens: the sender of a message or the challenge.
create function public.claim_pushes()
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

-- Browsers that are gone, or where the user forbade notifications.
create function public.delete_dead_push_subscriptions(p_endpoints text[])
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.push_subscriptions where endpoint = any (p_endpoints);
$$;

-- ---------------------------------------------------------------------------
-- Privileges and schedule
-- ---------------------------------------------------------------------------
revoke all on function
  public.push_public_key(),
  public.save_push_subscription(text, text, text, text),
  public.check_push_subscription(text, text),
  public.delete_push_subscription(text),
  public.queue_push(uuid, text, uuid),
  public.push_message(),
  public.push_friend_request(),
  public.push_challenge(),
  public.push_team_invitation(),
  public.push_team_message(),
  public.trigger_push(),
  public.start_push(),
  public.retry_push(),
  public.claim_pushes(),
  public.delete_dead_push_subscriptions(text[])
  from public, anon, authenticated, service_role;
grant execute on function
  public.push_public_key(),
  public.save_push_subscription(text, text, text, text),
  public.check_push_subscription(text, text),
  public.delete_push_subscription(text)
  to authenticated;
grant execute on function
  public.claim_pushes(),
  public.delete_dead_push_subscriptions(text[])
  to service_role;

select cron.schedule('retry-push', '* * * * *', 'select public.retry_push()');
