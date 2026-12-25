-- Profile page: betting statistics, who sees them, avatar limits.
-- Contract is verified by supabase/sql_checks/profile_stats_checks.sql.

-- Every signed-in user reads the avatar key of others.
alter table public.profiles
  add constraint profiles_avatar_key_length check (char_length(avatar_key) <= 40);

-- ---------------------------------------------------------------------------
-- Visibility of each kind of data
-- ---------------------------------------------------------------------------
create table public.profile_visibility (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  stats text not null default 'everyone' check (stats in ('everyone', 'friends', 'only_me')),
  rank text not null default 'everyone' check (rank in ('everyone', 'friends', 'only_me')),
  friends text not null default 'only_me' check (friends in ('everyone', 'friends', 'only_me')),
  balance text not null default 'only_me' check (balance in ('everyone', 'friends', 'only_me')),
  tickets text not null default 'only_me' check (tickets in ('everyone', 'friends', 'only_me'))
);

comment on table public.profile_visibility is
  'Who sees what of a user. No row means the defaults. The app only offers the private profile switch; friends, balance and tickets are not shown to others yet.';

alter table public.profile_visibility enable row level security;
revoke all on table public.profile_visibility from public, anon, authenticated, service_role;

-- Private: only friends see the statistics and the rank.
create function public.set_private_profile(p_private boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_audience text := case when p_private then 'friends' else 'everyone' end;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  insert into public.profile_visibility (user_id, stats, rank)
  values (v_user_id, v_audience, v_audience)
  on conflict (user_id) do update
    set stats = excluded.stats, rank = excluded.rank;
end;
$$;

-- ---------------------------------------------------------------------------
-- Statistics
-- ---------------------------------------------------------------------------

-- The only place that computes betting statistics; the leaderboard has to use
-- the same rules. Open tickets never count, refunded ones only as settled.
create function public.ticket_stats(p_user_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'settled', count(*),
    'won', count(*) filter (where t.status = 'won'),
    'lost', count(*) filter (where t.status = 'lost'),
    'net', coalesce(sum(t.payout::bigint - t.stake), 0),
    'biggest_win', coalesce(max(t.payout) filter (where t.status = 'won'), 0),
    -- Won tickets since the last lost one.
    'streak', count(*) filter (where t.status = 'won' and t.lost_later = 0)
  )
  from (
    select s.status, s.payout, s.stake,
           count(*) filter (where s.status = 'lost')
             over (order by s.settled_at desc, s.id desc) as lost_later
    from public.tickets s
    where s.user_id = p_user_id and s.status <> 'open'
  ) t;
$$;

revoke all on function public.ticket_stats(uuid)
  from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Profile page
-- ---------------------------------------------------------------------------

-- The profile of a user as the caller may see it, the own one without a
-- parameter. Null when there is none, or one of the two blocked the other.
-- "stats" is null when hidden. "relation" is self, friend, request_sent,
-- request_received or none; a rejected request still reads as sent.
create function public.get_profile(p_user_id uuid default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_viewer uuid := auth.uid();
  v_id uuid := coalesce(p_user_id, v_viewer);
  v_profile record;
  v_friend public.friends;
  v_relation text := 'none';
  v_audience text;
begin
  if v_viewer is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;

  -- The view leaves out blocked pairs.
  select p.id, p.nickname, p.avatar_key into v_profile
    from public.public_profiles p where p.id = v_id;
  if not found then
    return null;
  end if;

  if v_id = v_viewer then
    v_relation := 'self';
  else
    select f.* into v_friend
      from public.friends f
     where (f.user_id = v_viewer and f.friend_id = v_id)
        or (f.user_id = v_id and f.friend_id = v_viewer);
    if v_friend.status = 'accepted' then
      v_relation := 'friend';
    elsif v_friend.user_id = v_viewer then
      v_relation := 'request_sent';
    elsif v_friend.status = 'pending' then
      v_relation := 'request_received';
    end if;
  end if;

  select v.stats into v_audience
    from public.profile_visibility v where v.user_id = v_id;
  v_audience := coalesce(v_audience, 'everyone');

  return jsonb_build_object(
    'id', v_profile.id,
    'nickname', v_profile.nickname,
    'avatar_key', v_profile.avatar_key,
    'relation', v_relation,
    'is_private', v_audience <> 'everyone',
    'stats', case
      when v_relation = 'self'
        or v_audience = 'everyone'
        or (v_audience = 'friends' and v_relation = 'friend')
      then public.ticket_stats(v_id)
    end
  );
end;
$$;

revoke all on function
  public.set_private_profile(boolean),
  public.get_profile(uuid)
  from public, anon, authenticated, service_role;
grant execute on function
  public.set_private_profile(boolean),
  public.get_profile(uuid)
  to authenticated;
