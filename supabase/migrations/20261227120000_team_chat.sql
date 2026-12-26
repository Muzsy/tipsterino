-- The chat of a team: the messages of the members, and what happened to the team.
-- Contract is verified by supabase/sql_checks/team_chat_checks.sql.
-- See docs/core_logic/teams.md.
--
-- Clients read the messages through get_team_messages(). On the table they may
-- only select the id and the team, which is what realtime needs to tell them that
-- something is new.

create table public.team_messages (
  id uuid primary key default gen_random_uuid(),
  -- Order and page of the chat.
  seq bigint generated always as identity unique,
  team_id uuid not null references public.teams (id) on delete cascade,
  kind text not null check (kind in ('user', 'joined', 'left', 'round', 'match', 'result')),
  -- The sender, or who joined or left.
  user_id uuid references public.profiles (id) on delete cascade,
  -- Null after the captain deleted it.
  content text check (char_length(content) between 1 and 2000),
  deleted_at timestamptz,
  round_id uuid references public.team_rounds (id) on delete cascade,
  fixture_id bigint references public.fixtures (id),
  created_at timestamptz not null default clock_timestamp(),
  constraint team_messages_content check ((content is not null) = (kind = 'user' and deleted_at is null)),
  constraint team_messages_user check ((user_id is not null) = (kind in ('user', 'joined', 'left'))),
  constraint team_messages_round check ((round_id is not null) = (kind in ('round', 'match', 'result'))),
  constraint team_messages_fixture check ((fixture_id is not null) = (kind = 'match'))
);

create index team_messages_team_idx on public.team_messages (team_id, seq desc);
create index team_messages_user_idx on public.team_messages (user_id);

alter table public.team_members
  -- Everything up to this message is read.
  add column chat_read_seq bigint not null default 0;

-- ---------------------------------------------------------------------------
-- Who sees what
-- ---------------------------------------------------------------------------
create function public.is_team_member(p_team_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.app_setting('teams_enabled') = 1
     and exists (select 1 from public.team_members
                  where team_id = p_team_id and user_id = auth.uid() and left_at is null);
$$;

alter table public.team_messages enable row level security;
revoke all on table public.team_messages from public, anon, authenticated, service_role;
grant select (id, team_id) on table public.team_messages to authenticated;
create policy "Team messages signal to members"
  on public.team_messages
  for select
  to authenticated
  using (public.is_team_member(team_id));

alter publication supabase_realtime add table public.team_messages;

-- The messages the caller may see: of the current team, since joining it, and
-- none of a user in a blocked pair with the caller.
create function public.visible_team_messages()
returns setof public.team_messages
language sql
stable
security definer
set search_path = ''
as $$
  select x.*
    from public.team_members me
    join public.team_messages x on x.team_id = me.team_id and x.created_at >= me.joined_at
   where me.user_id = auth.uid() and me.left_at is null
     and (x.user_id is null
          or exists (select 1 from public.public_profiles p where p.id = x.user_id));
$$;

-- ---------------------------------------------------------------------------
-- What happened to the team
-- ---------------------------------------------------------------------------
create function public.tell_team_about_member()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- The founder is alone, there is nobody to tell.
  if tg_op = 'INSERT' and not new.is_captain then
    insert into public.team_messages (team_id, kind, user_id) values (new.team_id, 'joined', new.user_id);
  elsif tg_op = 'UPDATE' and old.left_at is null and new.left_at is not null then
    insert into public.team_messages (team_id, kind, user_id) values (new.team_id, 'left', new.user_id);
  end if;
  return null;
end;
$$;

create trigger team_members_tell_team
  after insert or update of left_at on public.team_members
  for each row execute function public.tell_team_about_member();

create function public.tell_team_about_round()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.team_messages (team_id, kind, round_id) values (new.team_id, 'round', new.round_id);
  return null;
end;
$$;

create trigger team_match_sides_tell_team
  after insert on public.team_match_sides
  for each row execute function public.tell_team_about_round();

-- Only to teams that tipped.
create function public.tell_teams_about_fixture()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.team_messages (team_id, kind, round_id, fixture_id)
  select distinct e.team_id, 'match', new.round_id, new.fixture_id
    from public.team_entries e
    join public.teams t on t.id = e.team_id and t.closed_at is null
   where e.round_id = new.round_id;
  return null;
end;
$$;

create trigger team_round_fixtures_tell_teams
  after update of result on public.team_round_fixtures
  for each row when (old.result is null and new.result is not null)
  execute function public.tell_teams_about_fixture();

create function public.tell_teams_about_result()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.team_messages (team_id, kind, round_id)
  select s.team_id, 'result', s.round_id
    from public.team_match_sides s
    join public.teams t on t.id = s.team_id and t.closed_at is null
   where s.match_id = new.id;
  return null;
end;
$$;

create trigger team_matches_tell_teams
  after update of finished_at on public.team_matches
  for each row when (old.finished_at is null and new.finished_at is not null)
  execute function public.tell_teams_about_result();

-- Nobody can read the chat of a closed team any more.
create function public.delete_chat_of_closed_team()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.team_messages where team_id = new.id;
  return null;
end;
$$;

create trigger teams_closed
  after update of closed_at on public.teams
  for each row when (old.closed_at is null and new.closed_at is not null)
  execute function public.delete_chat_of_closed_team();

-- ---------------------------------------------------------------------------
-- Reading
-- ---------------------------------------------------------------------------

-- The messages of the caller's team, newest first. The next page starts before
-- the seq of the last one. data belongs to the kind:
--   round, result: as in list_team_matches()
--   match: the teams, the goals, the result, and who hit it
create function public.get_team_messages(p_limit integer default 50, p_before bigint default null)
returns setof jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_caller();
begin
  return query
    select jsonb_build_object(
             'id', x.id,
             'seq', x.seq,
             'kind', x.kind,
             'created_at', x.created_at,
             'user_id', x.user_id,
             'nickname', p.nickname,
             'avatar_key', p.avatar_key,
             'is_me', coalesce(x.user_id = v_user_id, false),
             'content', x.content,
             'is_deleted', x.deleted_at is not null,
             'data', case
               when x.kind in ('round', 'result') then (
                 select public.team_match_result(m, x.team_id)
                   from public.team_match_sides s
                   join public.team_matches m on m.id = s.match_id
                  where s.round_id = x.round_id and s.team_id = x.team_id)
               when x.kind = 'match' then (
                 select jsonb_build_object(
                          'home_team', f.home_team,
                          'away_team', f.away_team,
                          'home_goals', f.home_goals,
                          'away_goals', f.away_goals,
                          'result', rf.result,
                          'hits', (
                            select coalesce(jsonb_agg(h.nickname order by h.nickname), '[]'::jsonb)
                              from public.team_entries e
                              join public.team_tips t on t.round_id = e.round_id and t.user_id = e.user_id
                              join public.public_profiles h on h.id = e.user_id
                             where e.round_id = x.round_id and e.team_id = x.team_id
                               and t.fixture_id = x.fixture_id and t.outcome = rf.result))
                   from public.team_round_fixtures rf
                   join public.fixtures f on f.id = rf.fixture_id
                  where rf.round_id = x.round_id and rf.fixture_id = x.fixture_id) end)
      from public.visible_team_messages() x
      left join public.public_profiles p on p.id = x.user_id
     where p_before is null or x.seq < p_before
     order by x.seq desc
     limit least(greatest(coalesce(p_limit, 50), 1), 100);
end;
$$;

-- What the others wrote since the caller last read the chat. What happened to the
-- team does not count.
create function public.unread_team_message_count()
returns bigint
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_caller();
begin
  return (
    select count(*)
      from public.visible_team_messages() x
      join public.team_members me on me.user_id = v_user_id and me.left_at is null
     where x.kind = 'user' and x.deleted_at is null and x.user_id <> v_user_id
       and x.seq > me.chat_read_seq);
end;
$$;

-- Everything up to the given message was on the caller's screen.
create function public.mark_team_chat_read(p_seq bigint)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := public.team_caller();
begin
  -- Never past the last message, or later ones would count as read.
  update public.team_members m
     set chat_read_seq = x.seq
    from (select max(seq) as seq from public.visible_team_messages() where seq <= p_seq) x
   where m.user_id = v_user_id and m.left_at is null and x.seq > m.chat_read_seq;
end;
$$;

-- ---------------------------------------------------------------------------
-- Writing
-- ---------------------------------------------------------------------------

-- Returns {"status": "sent"} or {"status": "rejected", "reason": ...} with
-- invalid, no_team or rate_limited.
create function public.send_team_message(p_content text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_me public.team_members := public.lock_own_membership();
  v_content text := btrim(p_content, E' \t\r\n');
begin
  if v_me.id is null then
    return jsonb_build_object('status', 'rejected', 'reason', 'no_team');
  end if;
  if coalesce(char_length(v_content), 0) not between 1 and 2000 then
    return jsonb_build_object('status', 'rejected', 'reason', 'invalid');
  end if;
  if not public.consume_bonus_rpc_token(v_me.user_id, 'team_message', 60, 20) then
    return jsonb_build_object('status', 'rejected', 'reason', 'rate_limited');
  end if;
  insert into public.team_messages (team_id, kind, user_id, content)
  values (v_me.team_id, 'user', v_me.user_id, v_content);
  return jsonb_build_object('status', 'sent');
end;
$$;

-- The captain's right. The place of the message stays. Returns whether it was done.
create function public.delete_team_message(p_message_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_me public.team_members := public.lock_own_membership();
begin
  if v_me.is_captain is not true then
    return false;
  end if;
  update public.team_messages
     set content = null, deleted_at = now()
   where id = p_message_id and team_id = v_me.team_id and kind = 'user' and deleted_at is null;
  return found;
end;
$$;

-- ---------------------------------------------------------------------------
-- Reports: also a message of the team, and the name of the team
-- ---------------------------------------------------------------------------
alter table public.reports
  drop constraint reports_target_type_check,
  add constraint reports_target_type_check
    check (target_type in ('message', 'profile', 'team_message', 'team')),
  add column team_message_id uuid references public.team_messages (id) on delete set null;

create unique index reports_team_message_ux on public.reports (reporter_id, team_message_id)
  where team_message_id is not null;
create unique index reports_team_ux on public.reports (reporter_id, reported_user_id)
  where target_type = 'team' and resolved_at is null;
create index reports_team_message_idx on public.reports (team_message_id);

-- Reports a received message, a profile, a message of the own team or its name.
-- The captain answers for the name.
-- Returns {"reported": true} or {"reported": false, "reason": ...} with
-- duplicate or rate_limited.
create or replace function public.report_content(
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
  v_team_message_id uuid;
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
  elsif p_target_type = 'team_message' then
    select x.user_id, x.id, x.content
      into v_reported_user_id, v_team_message_id, v_content
      from public.visible_team_messages() x
     where x.id = p_target_id and x.content is not null and x.user_id <> v_user_id;
  elsif p_target_type = 'team' then
    select c.user_id, t.name
      into v_reported_user_id, v_content
      from public.team_members me
      join public.teams t on t.id = me.team_id
      join public.team_members c on c.team_id = t.id and c.is_captain
     where me.user_id = v_user_id and me.left_at is null
       and t.id = p_target_id and c.user_id <> v_user_id;
  end if;
  if v_reported_user_id is null then
    raise exception 'target_not_found' using errcode = 'P0002';
  end if;

  if not public.consume_bonus_rpc_token(v_user_id, 'report_content', 3600, 20) then
    return jsonb_build_object('reported', false, 'reason', 'rate_limited');
  end if;

  insert into public.reports
    (reporter_id, reported_user_id, target_type, message_id, team_message_id, content, reason, note)
  values
    (v_user_id, v_reported_user_id, p_target_type, v_message_id, v_team_message_id, v_content,
     p_reason, nullif(btrim(p_note), ''))
  on conflict do nothing;
  if not found then
    return jsonb_build_object('reported', false, 'reason', 'duplicate');
  end if;
  return jsonb_build_object('reported', true);
end;
$$;

-- ---------------------------------------------------------------------------
-- Privileges
-- ---------------------------------------------------------------------------
revoke all on function
  public.is_team_member(uuid),
  public.visible_team_messages(),
  public.tell_team_about_member(),
  public.tell_team_about_round(),
  public.tell_teams_about_fixture(),
  public.tell_teams_about_result(),
  public.delete_chat_of_closed_team(),
  public.get_team_messages(integer, bigint),
  public.unread_team_message_count(),
  public.mark_team_chat_read(bigint),
  public.send_team_message(text),
  public.delete_team_message(uuid)
  from public, anon, authenticated, service_role;
grant execute on function
  -- Used by the policy above.
  public.is_team_member(uuid),
  public.get_team_messages(integer, bigint),
  public.unread_team_message_count(),
  public.mark_team_chat_read(bigint),
  public.send_team_message(text),
  public.delete_team_message(uuid)
  to authenticated;
