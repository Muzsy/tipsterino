-- The week and the month end with a result: a card for everyone who played, and
-- a medal for the first three of the leaderboard.
-- Contract is verified by supabase/sql_checks/period_results_checks.sql.
-- See docs/core_logic/leaderboard.md.

-- Medals are seen by other players, so there is no tester mode.
insert into public.app_settings (key, value, min_value, max_value, description) values
  ('period_results_enabled', 0, 0, 1,
   'A hét és a hónap lezárása, érmek (0 = ki, 1 = be)');

-- One row for each closed week and month, so that each is closed once.
create table public.closed_periods (
  id bigint generated always as identity primary key,
  period text not null check (period in ('week', 'month')),
  starts_at timestamptz not null,
  ends_at timestamptz not null check (ends_at > starts_at),
  -- Players with a place.
  players integer not null default 0,
  constraint closed_periods_once unique (period, starts_at)
);

-- The final result of everyone who had a won or lost ticket in the period.
create table public.period_results (
  closed_period_id bigint not null references public.closed_periods (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  -- On the list of everyone. Null with too few tickets or a private profile.
  rank integer check (rank > 0),
  net bigint not null,
  won integer not null,
  lost integer not null,
  -- The player has closed the card.
  seen_at timestamptz,
  primary key (closed_period_id, user_id)
);
create index period_results_user_id_idx on public.period_results (user_id);

alter table public.closed_periods enable row level security;
alter table public.period_results enable row level security;
revoke all on table public.closed_periods, public.period_results
  from public, anon, authenticated, service_role;

-- Stores the result of the last week and month once they are over. A ticket
-- belongs to the period of its settlement, so the result is final at once.
create function public.close_periods()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_period text;
  v_bounds record;
  v_id bigint;
  v_count integer := 0;
begin
  if public.app_setting('period_results_enabled') <> 1 then
    return 0;
  end if;

  foreach v_period in array array['week', 'month'] loop
    select b.* into v_bounds
      from public.period_bounds(v_period,
             (select starts_at from public.period_bounds(v_period, now())) - interval '1 second') b;
    insert into public.closed_periods (period, starts_at, ends_at)
      values (v_period, v_bounds.starts_at, v_bounds.ends_at)
      on conflict do nothing
      returning id into v_id;
    continue when v_id is null;
    v_count := v_count + 1;

    with public_ranks as (
      select r.user_id, r.rank
        from public.rank_users(
               (select array_agg(p.id)
                  from public.profiles p
                  left join public.profile_visibility v on v.user_id = p.id
                 where coalesce(v.rank, 'everyone') = 'everyone'),
               v_bounds.starts_at, v_bounds.ends_at) r
    )
    insert into public.period_results (closed_period_id, user_id, rank, net, won, lost)
    select v_id, r.user_id, k.rank, r.net, r.won, r.lost
      from public.rank_users((select array_agg(p.id) from public.profiles p),
                             v_bounds.starts_at, v_bounds.ends_at) r
      left join public_ranks k on k.user_id = r.user_id;

    update public.closed_periods c
       set players = (select count(*) from public.period_results r
                       where r.closed_period_id = v_id and r.rank is not null)
     where c.id = v_id;

    insert into public.user_events (user_id, type, code, amount)
    select r.user_id, 'medal', v_period, r.rank
      from public.period_results r
     where r.closed_period_id = v_id and r.rank <= 3
     order by r.rank, r.user_id;
  end loop;
  return v_count;
end;
$$;

-- The results the caller has not closed yet, for a week after the end.
create function public.get_period_results()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_viewer uuid := auth.uid();
begin
  if v_viewer is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('period_results_enabled') <> 1 then
    return '[]'::jsonb;
  end if;

  return (
    select coalesce(jsonb_agg(
             jsonb_build_object(
               'id', c.id, 'period', c.period, 'starts_at', c.starts_at, 'ends_at', c.ends_at,
               'players', c.players, 'rank', m.rank, 'net', m.net, 'won', m.won, 'lost', m.lost,
               'best_tip', (
                 select jsonb_build_object('home_team', f.home_team, 'away_team', f.away_team,
                                           'outcome', t.outcome, 'odds', t.odds)
                   from public.tickets k
                   join public.ticket_tips t on t.ticket_id = k.id and t.status = 'won'
                   join public.fixtures f on f.id = t.fixture_id
                  where k.user_id = v_viewer
                    and k.settled_at >= c.starts_at and k.settled_at < c.ends_at
                  order by t.odds desc, t.fixture_id limit 1),
               -- The best of the friends and the caller; null without a friend who played.
               'friends_winner', (
                 with circle as (
                   select r.*, p.nickname, p.avatar_key
                     from public.period_results r
                     -- The view leaves out blocked pairs.
                     join public.public_profiles p on p.id = r.user_id
                     left join public.profile_visibility v on v.user_id = r.user_id
                    where r.closed_period_id = c.id
                      and r.won + r.lost >= public.app_setting('leaderboard_min_tickets')
                      and (r.user_id = v_viewer
                           or (coalesce(v.rank, 'everyone') in ('everyone', 'friends')
                               and exists (
                                 select 1 from public.friends f
                                  where f.status = 'accepted'
                                    and ((f.user_id = v_viewer and f.friend_id = r.user_id)
                                      or (f.user_id = r.user_id and f.friend_id = v_viewer)))))
                 )
                 select jsonb_build_object('id', w.user_id, 'nickname', w.nickname,
                                           'avatar_key', w.avatar_key)
                   from circle w
                  where exists (select 1 from circle o where o.user_id <> v_viewer)
                  order by w.net desc, w.won::numeric / (w.won + w.lost) desc, w.won + w.lost desc,
                           w.nickname
                  limit 1))
             order by c.period desc), '[]'::jsonb)
      from public.closed_periods c
      join public.period_results m on m.closed_period_id = c.id and m.user_id = v_viewer
     where m.seen_at is null
       and c.ends_at > now() - interval '7 days');
end;
$$;

create function public.hide_period_result(p_id bigint)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.period_results
     set seen_at = now()
   where closed_period_id = p_id and user_id = auth.uid() and seen_at is null;
$$;

-- How many medals a player has, null when the caller may not see them.
create function public.get_medals(p_user_id uuid default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_viewer uuid := auth.uid();
  v_id uuid := coalesce(p_user_id, v_viewer);
begin
  if v_viewer is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('period_results_enabled') <> 1
     -- The same people see them as the statistics and the place.
     or public.get_profile(v_id) ->> 'level' is null
     or (v_id <> v_viewer and exists (
           select 1 from public.profile_visibility v
            where v.user_id = v_id and v.rank <> 'everyone')) then
    return null;
  end if;

  return (
    select coalesce(jsonb_agg(jsonb_build_object('period', x.period, 'place', x.rank, 'count', x.n)
                              order by x.period, x.rank), '[]'::jsonb)
      from (select c.period, r.rank, count(*) as n
              from public.period_results r
              join public.closed_periods c on c.id = r.closed_period_id
             where r.user_id = v_id and r.rank <= 3
             group by c.period, r.rank) x);
end;
$$;

-- The first three of the last closed month, for the mark on their avatars.
create function public.get_month_winners()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('period_results_enabled') <> 1 then
    return '[]'::jsonb;
  end if;
  return (
    select coalesce(jsonb_agg(jsonb_build_object('user_id', r.user_id, 'place', r.rank)
                              order by r.rank, r.user_id), '[]'::jsonb)
      from public.period_results r
      -- The view leaves out blocked pairs.
      join public.public_profiles p on p.id = r.user_id
      left join public.profile_visibility v on v.user_id = r.user_id
     where r.closed_period_id = (
             select c.id from public.closed_periods c
              where c.period = 'month' order by c.starts_at desc limit 1)
       and r.rank <= 3
       and (r.user_id = auth.uid() or coalesce(v.rank, 'everyone') = 'everyone'));
end;
$$;

revoke all on function
  public.close_periods(),
  public.get_period_results(),
  public.hide_period_result(bigint),
  public.get_medals(uuid),
  public.get_month_winners()
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_period_results(),
  public.hide_period_result(bigint),
  public.get_medals(uuid),
  public.get_month_winners()
  to authenticated;

-- Does nothing until a week or a month is over.
select cron.schedule('close-periods', '3-59/10 * * * *', 'select public.close_periods()');
