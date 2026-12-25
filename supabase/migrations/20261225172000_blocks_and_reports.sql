-- Blocking users, reporting messages and profiles, unread message counts.
-- Contract is verified by supabase/sql_checks/blocks_and_reports_checks.sql.

-- ---------------------------------------------------------------------------
-- Blocks
-- ---------------------------------------------------------------------------
create table public.blocks (
  blocker_id uuid not null references public.profiles(id) on delete cascade,
  blocked_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint blocks_no_self check (blocker_id <> blocked_id)
);

comment on table public.blocks is
  'Who blocked whom. Clients only reach it through functions, so that the blocked user cannot find out.';

create index blocks_blocked_idx on public.blocks (blocked_id);

alter table public.blocks enable row level security;
revoke all on table public.blocks from public, anon, authenticated, service_role;

-- Blocked pairs do not see each other's profile, in either direction.
create or replace view public.public_profiles
  with (security_barrier = true) as
  select p.id, p.nickname, p.avatar_key
  from public.profiles p
  where not exists (
    select 1
    from public.blocks b
    where (b.blocker_id = auth.uid() and b.blocked_id = p.id)
       or (b.blocker_id = p.id and b.blocked_id = auth.uid())
  );

-- Serializes blocking and friend requests of the same two users. Without it a
-- request sent at the same moment as the block could survive the block.
create function public.lock_user_pair(p_a uuid, p_b uuid)
returns void
language sql
set search_path = ''
as $$
  select pg_advisory_xact_lock(
    hashtextextended('user_pair:' || least(p_a, p_b) || ':' || greatest(p_a, p_b), 0)
  );
$$;

revoke all on function public.lock_user_pair(uuid, uuid)
  from public, anon, authenticated, service_role;

create function public.refuse_request_between_blocked_users()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.lock_user_pair(new.user_id, new.friend_id);
  if exists (
    select 1
    from public.blocks b
    where (b.blocker_id = new.user_id and b.blocked_id = new.friend_id)
       or (b.blocker_id = new.friend_id and b.blocked_id = new.user_id)
  ) then
    -- The same answer as for any other forbidden request.
    raise exception 'request_refused' using errcode = '42501';
  end if;
  return new;
end;
$$;

revoke all on function public.refuse_request_between_blocked_users()
  from public, anon, authenticated, service_role;

create trigger friends_refuse_blocked
  before insert on public.friends
  for each row execute function public.refuse_request_between_blocked_users();

-- Blocks a user and ends the friendship. Messages need a friendship, so they
-- stop as well. Repeating the call changes nothing.
create function public.block_user(p_user_id uuid)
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

  perform public.lock_user_pair(v_user_id, p_user_id);
  insert into public.blocks (blocker_id, blocked_id)
  values (v_user_id, p_user_id)
  on conflict do nothing;

  -- A rejection of the caller's own request stays. Otherwise blocking and
  -- unblocking would be a way to ask again.
  delete from public.friends f
  where (f.user_id = p_user_id and f.friend_id = v_user_id)
     or (f.user_id = v_user_id and f.friend_id = p_user_id and f.status <> 'rejected');
end;
$$;

create function public.unblock_user(p_user_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.blocks
  where blocker_id = auth.uid() and blocked_id = p_user_id;
$$;

-- The users blocked by the caller, latest first.
create function public.list_blocked_users()
returns table (id uuid, nickname text, avatar_key text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.nickname, p.avatar_key
  from public.blocks b
  join public.profiles p on p.id = b.blocked_id
  where b.blocker_id = auth.uid()
  order by b.created_at desc, p.nickname;
$$;

-- ---------------------------------------------------------------------------
-- Reports
-- ---------------------------------------------------------------------------
create table public.reports (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  reporter_id uuid references public.profiles(id) on delete set null,
  reported_user_id uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('message', 'profile')),
  message_id uuid references public.messages(id) on delete set null,
  -- Copied when reported: a message disappears with either of its two users.
  content text not null,
  reason text not null check (reason in ('spam', 'offensive', 'off_topic', 'other')),
  note text check (char_length(note) <= 500),
  resolved_at timestamptz,
  constraint reports_other_needs_note check (reason <> 'other' or note is not null)
);

comment on table public.reports is
  'Reported messages and profiles. Not readable by clients; the message is the only part of the conversation in it.';

create unique index reports_message_ux on public.reports (reporter_id, message_id)
  where message_id is not null;
-- A profile can be reported again after the earlier report was resolved.
create unique index reports_profile_ux on public.reports (reporter_id, reported_user_id)
  where target_type = 'profile' and resolved_at is null;
create index reports_open_idx on public.reports (created_at) where resolved_at is null;
create index reports_reported_user_idx on public.reports (reported_user_id);
create index reports_message_idx on public.reports (message_id);

alter table public.reports enable row level security;
revoke all on table public.reports from public, anon, authenticated, service_role;

-- Reports a received message or a profile.
-- Returns {"reported": true} or {"reported": false, "reason": ...} with
-- duplicate or rate_limited.
create function public.report_content(
  p_target_type text,
  p_target_id uuid,
  p_reason text,
  p_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_reported_user_id uuid;
  v_message_id uuid;
  v_content text;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;

  if p_target_type = 'message' then
    select m.sender_id, m.id, m.content
      into v_reported_user_id, v_message_id, v_content
      from public.messages m
     where m.id = p_target_id and m.receiver_id = v_user_id;
  elsif p_target_type = 'profile' then
    select p.id, p.nickname
      into v_reported_user_id, v_content
      from public.profiles p
     where p.id = p_target_id and p.id <> v_user_id;
  end if;
  if v_reported_user_id is null then
    raise exception 'target_not_found' using errcode = 'P0002';
  end if;

  if not public.consume_bonus_rpc_token(v_user_id, 'report_content', 3600, 20) then
    return jsonb_build_object('reported', false, 'reason', 'rate_limited');
  end if;

  insert into public.reports
    (reporter_id, reported_user_id, target_type, message_id, content, reason, note)
  values
    (v_user_id, v_reported_user_id, p_target_type, v_message_id, v_content,
     p_reason, nullif(btrim(p_note), ''))
  on conflict do nothing;
  if not found then
    return jsonb_build_object('reported', false, 'reason', 'duplicate');
  end if;
  return jsonb_build_object('reported', true);
end;
$$;

-- ---------------------------------------------------------------------------
-- Unread messages of the caller, by sender
-- ---------------------------------------------------------------------------
create index messages_unread_idx on public.messages (receiver_id, sender_id)
  where read_at is null;

create function public.unread_message_counts()
returns table (sender_id uuid, unread bigint)
language sql
stable
set search_path = ''
as $$
  select m.sender_id, count(*)
  from public.messages m
  where m.receiver_id = auth.uid() and m.read_at is null
  group by m.sender_id;
$$;

revoke all on function
  public.block_user(uuid),
  public.unblock_user(uuid),
  public.list_blocked_users(),
  public.report_content(text, uuid, text, text),
  public.unread_message_counts()
  from public, anon, authenticated, service_role;
grant execute on function
  public.block_user(uuid),
  public.unblock_user(uuid),
  public.list_blocked_users(),
  public.report_content(text, uuid, text, text),
  public.unread_message_counts()
  to authenticated;
