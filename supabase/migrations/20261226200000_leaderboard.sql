-- Leaderboard: net result of settled tickets, weekly, monthly and overall.
-- Contract is verified by supabase/sql_checks/leaderboard_checks.sql.
-- See docs/core_logic/leaderboard.md.

create index tickets_ranked_settled_at_idx on public.tickets (settled_at)
  where status in ('won', 'lost');

-- The day, week or month around a moment, by the Hungarian calendar. The end is
-- exclusive. Weeks start on Monday. "all" has no limits: both ends are null.
create function public.period_bounds(
  p_period text,
  p_at timestamptz,
  out starts_at timestamptz,
  out ends_at timestamptz
)
language plpgsql
stable
set search_path = ''
as $$
declare
  v_start timestamp;
begin
  if p_period = 'all' then
    return;
  end if;
  if p_period is null or p_period not in ('day', 'week', 'month') then
    raise exception 'invalid_period' using errcode = '22023';
  end if;
  v_start := date_trunc(p_period, p_at at time zone 'Europe/Budapest');
  starts_at := v_start at time zone 'Europe/Budapest';
  ends_at := (v_start + ('1 ' || p_period)::interval) at time zone 'Europe/Budapest';
end;
$$;

-- The only place that ranks users. Takes the users to compare, so every list
-- (everyone, friends, later a team) shares the same rules. Refunded tickets do
-- not count. Users below leaderboard_min_tickets are returned without a rank,
-- users without a won or lost ticket in the period are left out.
create function public.rank_users(
  p_user_ids uuid[],
  p_starts_at timestamptz,
  p_ends_at timestamptz
)
returns table (user_id uuid, rank bigint, net bigint, won bigint, lost bigint)
language sql
stable
security definer
set search_path = ''
as $$
  with results as (
    select t.user_id,
           sum(t.payout::bigint - t.stake)::bigint as net,
           count(*) filter (where t.status = 'won') as won,
           count(*) filter (where t.status = 'lost') as lost,
           count(*) >= (select public.app_setting('leaderboard_min_tickets')) as is_ranked
      from unnest(p_user_ids) as u(id)
      join public.tickets t on t.user_id = u.id
     where t.status in ('won', 'lost')
       and (p_starts_at is null or t.settled_at >= p_starts_at)
       and (p_ends_at is null or t.settled_at < p_ends_at)
     group by t.user_id
  )
  select r.user_id,
         case when r.is_ranked then
           rank() over (
             partition by r.is_ranked
             order by r.net desc, r.won::numeric / (r.won + r.lost) desc, r.won + r.lost desc
           )
         end,
         r.net, r.won, r.lost
    from results r;
$$;

-- The current week, month or the overall list as the caller may see it.
-- Guests may read the list of everyone.
--
-- p_period: week, month or all. p_scope: everyone or friends (with the caller).
-- "entries" holds the first 100 rows. "me" is the caller's own row, also when
-- it is further down; its rank is null below "min_tickets". Null for guests.
--
-- Blocked pairs do not see each other. A private profile is only on the lists
-- of its friends, and on the own one. Hidden users do not take up a rank, so
-- nobody can tell from a gap that somebody is hidden.
create function public.get_leaderboard(p_period text, p_scope text default 'everyone')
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
  if p_period is null or p_period not in ('week', 'month', 'all') then
    raise exception 'invalid_period' using errcode = '22023';
  end if;
  if p_scope is null or p_scope not in ('everyone', 'friends') then
    raise exception 'invalid_scope' using errcode = '22023';
  end if;
  if p_scope = 'friends' and v_viewer is null then
    raise exception 'not_authenticated' using errcode = '28000';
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

revoke all on function
  public.period_bounds(text, timestamptz),
  public.rank_users(uuid[], timestamptz, timestamptz),
  public.get_leaderboard(text, text)
  from public, anon, authenticated, service_role;
grant execute on function public.get_leaderboard(text, text) to anon, authenticated;
