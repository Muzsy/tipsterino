-- A busy conversation must not fill the notifications: while its messages are
-- unread, a closed website gets at most one a day about it, not one an hour.
-- See docs/core_logic/push.md

create or replace function public.push_message()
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
       and m.created_at > new.created_at - interval '1 day') then
    perform public.queue_push(new.receiver_id, 'message', new.id);
  end if;
  return null;
end;
$$;

create or replace function public.push_team_message()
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
           and x.created_at > new.created_at - interval '1 day');
  return null;
end;
$$;
