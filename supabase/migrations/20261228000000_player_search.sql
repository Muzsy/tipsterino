-- Finding players by username without giving away the list of all of them. Until
-- now anyone could read the whole public_profiles view, even without an account.
-- Contract is verified by supabase/sql_checks/player_search_checks.sql.
-- See docs/data_model/profiles_table_doc.md.

-- The view stays for the functions, which leave out blocked pairs with it.
revoke all on table public.public_profiles from public, anon, authenticated, service_role;

-- The public profiles of the given users, for lists that already know the ids.
create function public.get_public_profiles(p_ids uuid[])
returns table (id uuid, nickname text, avatar_key text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, p.nickname, p.avatar_key
    from public.public_profiles p
   where auth.uid() is not null and p.id = any (p_ids);
$$;

-- Counts a search of the user, in any part of the app. Fails above the limit,
-- which is far more than typing names needs.
create function public.count_player_search(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.consume_bonus_rpc_token(p_user_id, 'player_search', 3600, 200) then
    raise exception 'rate_limited' using errcode = 'P0001';
  end if;
end;
$$;

-- At most 20 of the other players whose username contains the text: the exact name
-- first, then those that start with it. Nothing for a single character.
create function public.search_players(p_search text)
returns table (id uuid, nickname text, avatar_key text)
language plpgsql
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_user_id uuid := auth.uid();
  v_search text := lower(btrim(p_search));
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if v_search is null or length(v_search) < 2 then
    return;
  end if;
  perform public.count_player_search(v_user_id);
  return query
    select p.id, p.nickname, p.avatar_key
      from public.public_profiles p
     where p.id <> v_user_id and strpos(lower(p.nickname), v_search) > 0
     order by lower(p.nickname) = v_search desc, strpos(lower(p.nickname), v_search) = 1 desc,
              lower(p.nickname), p.id
     limit 20;
end;
$$;

-- As in 20261227180000_team_invitations.sql, but the searches are counted, so it is
-- not stable any more.
create or replace function public.list_team_invitees(p_search text default null)
returns setof jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me public.team_members;
  v_search text := lower(btrim(p_search));
begin
  select * into v_me
    from public.team_members where user_id = public.team_caller() and left_at is null;
  if v_me.id is null or length(v_search) < 2 then
    return;
  end if;
  if v_search is not null then
    perform public.count_player_search(v_me.user_id);
  end if;
  return query
    select jsonb_build_object(
             'user_id', p.id,
             'nickname', p.nickname,
             'avatar_key', p.avatar_key,
             'state', public.team_invite_state(v_me, p.id))
      from (
        select p.id, p.nickname, p.avatar_key
          from public.public_profiles p
         where p.id <> v_me.user_id
           and case when v_search is null then public.is_friend_of(v_me.user_id, p.id)
                    else strpos(lower(p.nickname), v_search) > 0 end
         -- The exact name first, then those that start with it.
         order by lower(p.nickname) = v_search desc, strpos(lower(p.nickname), v_search) = 1 desc,
                  lower(p.nickname), p.id
         limit case when v_search is null then null else 20 end) p
     order by lower(p.nickname) = v_search desc, strpos(lower(p.nickname), v_search) = 1 desc,
              lower(p.nickname), p.id;
end;
$$;

revoke all on function
  public.get_public_profiles(uuid[]),
  public.count_player_search(uuid),
  public.search_players(text)
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_public_profiles(uuid[]),
  public.search_players(text)
  to authenticated;
