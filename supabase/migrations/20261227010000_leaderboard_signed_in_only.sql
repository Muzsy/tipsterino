-- The leaderboard is for signed-in users only: names and results of the players
-- must not be open to everybody by default. The rest of the function is unchanged.
-- Contract is verified by supabase/sql_checks/leaderboard_checks.sql.
-- See docs/core_logic/leaderboard.md.

create or replace function public.get_leaderboard(p_period text, p_scope text default 'everyone')
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_viewer uuid := auth.uid();
  v_starts_at timestamptz;
  v_ends_at timestamptz;
  v_user_ids uuid[];
  v_entries jsonb;
  v_me jsonb;
begin
  if v_viewer is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_period is null or p_period not in ('week', 'month', 'all') then
    raise exception 'invalid_period' using errcode = '22023';
  end if;
  if p_scope is null or p_scope not in ('everyone', 'friends') then
    raise exception 'invalid_scope' using errcode = '22023';
  end if;

  select b.starts_at, b.ends_at into v_starts_at, v_ends_at
    from public.period_bounds(p_period, now()) b;

  -- The view leaves out blocked pairs.
  select array_agg(p.id) into v_user_ids
    from public.public_profiles p
    left join public.profile_visibility v on v.user_id = p.id
   where p.id = v_viewer
      or (p_scope = 'everyone' and coalesce(v.rank, 'everyone') = 'everyone')
      or (p_scope = 'friends'
          and coalesce(v.rank, 'everyone') in ('everyone', 'friends')
          and exists (
            select 1
              from public.friends f
             where f.status = 'accepted'
               and ((f.user_id = v_viewer and f.friend_id = p.id)
                 or (f.user_id = p.id and f.friend_id = v_viewer))
          ));

  with ranked as (
    select r.user_id, r.rank, p.nickname,
           jsonb_build_object(
             'rank', r.rank,
             'user_id', r.user_id,
             'nickname', p.nickname,
             'avatar_key', p.avatar_key,
             'net', r.net,
             'won', r.won,
             'lost', r.lost
           ) as entry
      from public.rank_users(v_user_ids, v_starts_at, v_ends_at) r
      join public.profiles p on p.id = r.user_id
  )
  select
    (select coalesce(jsonb_agg(t.entry order by t.rank, t.nickname), '[]'::jsonb)
       from (select * from ranked where rank is not null order by rank, nickname limit 100) t),
    (select r.entry from ranked r where r.user_id = v_viewer)
    into v_entries, v_me;

  -- Without a won or lost ticket in the period.
  if v_me is null then
    select jsonb_build_object(
             'rank', null, 'user_id', p.id, 'nickname', p.nickname,
             'avatar_key', p.avatar_key, 'net', 0, 'won', 0, 'lost', 0)
      into v_me
      from public.profiles p where p.id = v_viewer;
  end if;

  return jsonb_build_object(
    'period', p_period,
    'scope', p_scope,
    'starts_at', v_starts_at,
    'ends_at', v_ends_at,
    'updated_at', now(),
    'min_tickets', public.app_setting('leaderboard_min_tickets'),
    'entries', v_entries,
    'me', v_me
  );
end;
$$;

revoke all on function public.get_leaderboard(text, text)
  from public, anon, authenticated, service_role;
grant execute on function public.get_leaderboard(text, text) to authenticated;
