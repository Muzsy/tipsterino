-- Friends + chat permission hardening.
-- Contract is verified by supabase/sql_checks/friends_chat_permissions_checks.sql.

-- ---------------------------------------------------------------------------
-- Friends: one row per pair, regardless of direction
-- ---------------------------------------------------------------------------

-- Keep the strongest row of duplicated pairs (accepted, then pending, then oldest).
delete from public.friends f
using (
  select
    user_id,
    friend_id,
    row_number() over (
      partition by least(user_id, friend_id), greatest(user_id, friend_id)
      order by
        case status when 'accepted' then 1 when 'pending' then 2 else 3 end,
        created_at,
        user_id
    ) as rn
  from public.friends
) ranked
where ranked.rn > 1
  and f.user_id = ranked.user_id
  and f.friend_id = ranked.friend_id;

create unique index if not exists friends_pair_ux
  on public.friends (least(user_id, friend_id), greatest(user_id, friend_id));

-- A table in a realtime publication needs a replica identity, otherwise every
-- UPDATE and DELETE on it fails. The primary key provides it.
alter table public.friends
  drop constraint if exists friends_user_friend_unique,
  add constraint friends_pkey primary key (user_id, friend_id);

-- ---------------------------------------------------------------------------
-- Friends: privileges and policies
-- ---------------------------------------------------------------------------
revoke all on table public.friends from public, anon, authenticated;
grant select, delete on table public.friends to authenticated;
grant insert (user_id, friend_id, status) on table public.friends to authenticated;
grant update (status) on table public.friends to authenticated;

drop policy if exists "Friends select own relationships" on public.friends;
create policy "Friends select own relationships"
  on public.friends
  for select
  to authenticated
  using (auth.uid() = user_id or auth.uid() = friend_id);

drop policy if exists "Friends insert requester only" on public.friends;
create policy "Friends insert requester only"
  on public.friends
  for insert
  to authenticated
  with check (auth.uid() = user_id and status = 'pending');

-- Only the addressee answers, and only while the request is pending.
drop policy if exists "Friends update participants" on public.friends;
drop policy if exists "Friends update addressee" on public.friends;
create policy "Friends update addressee"
  on public.friends
  for update
  to authenticated
  using (auth.uid() = friend_id and status = 'pending')
  with check (auth.uid() = friend_id and status in ('accepted', 'rejected'));

-- A rejected requester cannot clear the rejection to send a new request.
drop policy if exists "Friends delete participants" on public.friends;
create policy "Friends delete participants"
  on public.friends
  for delete
  to authenticated
  using (
    auth.uid() = friend_id
    or (auth.uid() = user_id and status <> 'rejected')
  );

-- ---------------------------------------------------------------------------
-- Messages: privileges and policies
-- ---------------------------------------------------------------------------
revoke all on table public.messages from public, anon, authenticated;
grant select on table public.messages to authenticated;
grant insert (sender_id, receiver_id, content) on table public.messages to authenticated;
grant update (read_at) on table public.messages to authenticated;

drop policy if exists "Messages select participants" on public.messages;
create policy "Messages select participants"
  on public.messages
  for select
  to authenticated
  using (auth.uid() = sender_id or auth.uid() = receiver_id);

drop policy if exists "Messages insert sender" on public.messages;
drop policy if exists "Messages insert sender to friend" on public.messages;
create policy "Messages insert sender to friend"
  on public.messages
  for insert
  to authenticated
  with check (
    auth.uid() = sender_id
    and exists (
      select 1
      from public.friends f
      where f.status = 'accepted'
        and (
          (f.user_id = sender_id and f.friend_id = receiver_id)
          or (f.user_id = receiver_id and f.friend_id = sender_id)
        )
    )
  );

drop policy if exists "Messages update participants" on public.messages;
drop policy if exists "Messages update receiver" on public.messages;
create policy "Messages update receiver"
  on public.messages
  for update
  to authenticated
  using (auth.uid() = receiver_id)
  with check (auth.uid() = receiver_id);

-- Messages cannot be deleted from the client by either side.
drop policy if exists "Messages delete participants" on public.messages;

-- ---------------------------------------------------------------------------
-- Realtime: live updates for both tables
-- ---------------------------------------------------------------------------
do $$
declare
  v_table text;
begin
  foreach v_table in array array['friends', 'messages'] loop
    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = v_table
    ) then
      execute format('alter publication supabase_realtime add table public.%I', v_table);
    end if;
  end loop;
end;
$$;
