-- Match feed: one card per match with the tips of the caller's friends.
-- Contract is verified by supabase/sql_checks/match_feed_checks.sql.
-- See docs/core_logic/match_feed.md.
--
-- Switched off until the privacy notice covers it (feed_enabled).

insert into public.app_settings (key, value, min_value, max_value, description) values
  ('feed_enabled', 0, 0, 1, 'Meccskártyák a barátok tippjeivel (0 = ki, 1 = be); csak a bekapcsolás után leadott tipp látszik'),
  ('feed_min_tippers', 10, 5, 1000, 'Meccskártya: ennyi tippelőtől látszik a játékosok megoszlása');

-- Whole tickets stay hidden (the "tickets" column). This is about single tips
-- after the kickoff, without the stake and the payout.
alter table public.profile_visibility
  add column tips text not null default 'friends' check (tips in ('friends', 'only_me'));

comment on table public.profile_visibility is
  'Who sees what of a user. No row means the defaults. The app offers the private profile switch and the tips switch; friends, balance and tickets are not shown to others.';

create table public.tip_reactions (
  fixture_id bigint not null references public.fixtures (id) on delete cascade,
  -- Whose tip on the match.
  tipper_id uuid not null references public.profiles (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  reaction text not null check (reaction in ('clap', 'sweat', 'fire', 'shock')),
  created_at timestamptz not null default now(),
  primary key (fixture_id, tipper_id, user_id),
  constraint tip_reactions_not_own check (tipper_id <> user_id)
);

create index tip_reactions_tipper_idx on public.tip_reactions (tipper_id, created_at);
create index tip_reactions_user_idx on public.tip_reactions (user_id);

alter table public.tip_reactions enable row level security;
revoke all on table public.tip_reactions from public, anon, authenticated, service_role;

-- One row a day for the user whose tips got reactions.
create unique index user_events_tip_reactions_ux
  on public.user_events (user_id, (payload ->> 'day'))
  where type = 'tip_reactions';

-- ---------------------------------------------------------------------------
-- Rules, each in one place
-- ---------------------------------------------------------------------------

-- Tips submitted before this moment are never shown to others: their owners
-- were told that nobody sees them. Null while the feed is off.
create function public.feed_since()
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select s.updated_at from public.app_settings s where s.key = 'feed_enabled' and s.value = 1;
$$;

-- Whether tips on the match may be shown. A postponed match hides them again,
-- because it can be bet on once more.
create function public.tips_revealed(p_fixture public.fixtures)
returns boolean
language sql
stable
set search_path = ''
as $$
  select now() >= p_fixture.kickoff_at
     and p_fixture.status not in ('TBD', 'PST', 'CANC', 'AWD', 'WO');
$$;

-- Friends of a user who share their tips. Blocking ends the friendship.
create function public.friends_sharing_tips(p_user_id uuid)
returns setof uuid
language sql
stable
security definer
set search_path = ''
as $$
  select x.id
    from (
      select case when f.user_id = p_user_id then f.friend_id else f.user_id end as id
        from public.friends f
       where f.status = 'accepted' and p_user_id in (f.user_id, f.friend_id)
    ) x
    left join public.profile_visibility v on v.user_id = x.id
   where coalesce(v.tips, 'friends') = 'friends';
$$;

-- ---------------------------------------------------------------------------
-- Reading
-- ---------------------------------------------------------------------------

-- The caller's cards: matches with friends first, then the closest to now.
-- An empty array while the feed is off.
create function public.get_match_feed(p_limit integer default 50)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_since timestamptz := public.feed_since();
  v_today date := (now() at time zone 'Europe/Budapest')::date;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if v_since is null then
    return '[]'::jsonb;
  end if;

  return (
    with matches as materialized (
      select f as fixture, f.id, f.kickoff_at, public.tips_revealed(f) as revealed
        from public.fixtures f
       where f.kickoff_at < now() + interval '24 hours'
         and f.kickoff_at >= (v_today - 1)::timestamp at time zone 'Europe/Budapest'
         and (public.tips_revealed(f) or (f.status = 'NS' and now() < f.kickoff_at))
    ),
    tips as materialized (
      -- The same tip on several tickets is one tip.
      select distinct t.fixture_id, k.user_id, t.outcome
        from public.tickets k
        join public.ticket_tips t on t.ticket_id = k.id
        join matches m on m.id = t.fixture_id
       where k.user_id = v_user_id
          or (k.created_at >= v_since
              and k.user_id in (select public.friends_sharing_tips(v_user_id)))
    ),
    cards as (
      select m.*, x.friends, x.my_outcomes
        from matches m
        join (
          select t.fixture_id,
                 count(distinct t.user_id) filter (where t.user_id <> v_user_id) as friends,
                 coalesce(jsonb_agg(t.outcome order by t.outcome)
                            filter (where t.user_id = v_user_id), '[]') as my_outcomes
            from tips t
           group by t.fixture_id
        ) x on x.fixture_id = m.id
       where m.revealed or x.friends > 0
       order by x.friends = 0, abs(extract(epoch from m.kickoff_at - now())), m.id
       limit least(greatest(coalesce(p_limit, 50), 1), 100)
    )
    select coalesce(jsonb_agg(
      jsonb_build_object(
        'fixture_id', c.id,
        'league_name', l.name,
        'home_team', (c.fixture).home_team,
        'away_team', (c.fixture).away_team,
        'kickoff_at', c.kickoff_at,
        'betting_closes_at',
          c.kickoff_at - make_interval(mins => public.app_setting('bet_close_minutes')),
        'revealed', c.revealed,
        'home_goals', case when r.finished then (c.fixture).home_goals end,
        'away_goals', case when r.finished then (c.fixture).away_goals end,
        'result', case when r.finished then
          case sign((c.fixture).home_goals - (c.fixture).away_goals)
            when 1 then 'home' when 0 then 'draw' else 'away' end end,
        'odds_home', o.home,
        'odds_draw', o.draw,
        'odds_away', o.away,
        'my_outcomes', c.my_outcomes,
        'my_reactions', case when c.revealed
          then public.tip_reaction_counts(c.id, v_user_id) else '{}'::jsonb end,
        'friend_count', c.friends,
        -- The only place that gives away a friend's tip.
        'friends', case when c.revealed then (
          select coalesce(jsonb_agg(
                   jsonb_build_object(
                     'id', p.id,
                     'nickname', p.nickname,
                     'avatar_key', p.avatar_key,
                     'outcomes', x.outcomes,
                     'reactions', public.tip_reaction_counts(c.id, p.id),
                     'my_reaction', (
                       select tr.reaction from public.tip_reactions tr
                        where tr.fixture_id = c.id and tr.tipper_id = p.id
                          and tr.user_id = v_user_id)
                   ) order by p.nickname), '[]')
            from (
              select t.user_id, jsonb_agg(t.outcome order by t.outcome) as outcomes
                from tips t
               where t.fixture_id = c.id and t.user_id <> v_user_id
               group by t.user_id
            ) x
            join public.public_profiles p on p.id = x.user_id
        ) else '[]'::jsonb end,
        'community', case when c.revealed and c.friends = 0
          then public.tip_shares(c.id, v_since) end
      )
      order by c.friends = 0, abs(extract(epoch from c.kickoff_at - now())), c.id
    ), '[]'::jsonb)
    from cards c
    join public.leagues l on l.id = (c.fixture).league_id
    left join public.odds o on o.fixture_id = c.id
    cross join lateral (
      select (c.fixture).status in ('FT', 'AET', 'PEN')
             and (c.fixture).home_goals is not null as finished
    ) r
  );
end;
$$;

-- {"clap": 2, "fire": 1}. Who reacted is not told.
create function public.tip_reaction_counts(p_fixture_id bigint, p_tipper_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_object_agg(r.reaction, r.n), '{}'::jsonb)
    from (
      select reaction, count(*) as n
        from public.tip_reactions
       where fixture_id = p_fixture_id and tipper_id = p_tipper_id
       group by reaction
    ) r;
$$;

-- How all players tipped, in per cent, without the ones who do not share their
-- tips. Null below feed_min_tippers, where it could give somebody away.
create function public.tip_shares(p_fixture_id bigint, p_since timestamptz)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
           'home', round(100.0 * count(*) filter (where t.outcome = 'home') / count(*)),
           'draw', round(100.0 * count(*) filter (where t.outcome = 'draw') / count(*)),
           'away', round(100.0 * count(*) filter (where t.outcome = 'away') / count(*)))
    from (
      select distinct k.user_id, tt.outcome
        from public.ticket_tips tt
        join public.tickets k on k.id = tt.ticket_id
        left join public.profile_visibility v on v.user_id = k.user_id
       where tt.fixture_id = p_fixture_id
         and k.created_at >= p_since
         and coalesce(v.tips, 'friends') = 'friends'
    ) t
  having count(distinct t.user_id) >= public.app_setting('feed_min_tippers');
$$;

-- ---------------------------------------------------------------------------
-- Reactions
-- ---------------------------------------------------------------------------

-- Sets, replaces or (with null) removes the caller's reaction to a friend's tip.
-- Returns whether there is such a visible tip.
create function public.react_to_tip(p_fixture_id bigint, p_tipper_id uuid, p_reaction text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_created_at timestamptz;
  v_day date;
  v_count integer;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_reaction not in ('clap', 'sweat', 'fire', 'shock') then
    raise exception 'invalid_request' using errcode = '22023';
  end if;

  -- The end of the friendship at the same moment waits, then deletes this too.
  perform public.lock_user_pair(v_user_id, p_tipper_id);
  if not exists (
    select 1
      from public.fixtures f
      join public.ticket_tips t on t.fixture_id = f.id
      join public.tickets k on k.id = t.ticket_id
     where f.id = p_fixture_id
       and public.tips_revealed(f)
       and k.user_id = p_tipper_id
       and k.created_at >= public.feed_since()
       and p_tipper_id in (select public.friends_sharing_tips(v_user_id))
  ) then
    return false;
  end if;

  -- One at a time per tipper, so the daily count is right.
  perform pg_advisory_xact_lock(hashtext('tip_reactions'), hashtext(p_tipper_id::text));
  if p_reaction is null then
    delete from public.tip_reactions
     where fixture_id = p_fixture_id and tipper_id = p_tipper_id and user_id = v_user_id
    returning created_at into v_created_at;
  else
    insert into public.tip_reactions (fixture_id, tipper_id, user_id, reaction)
    values (p_fixture_id, p_tipper_id, v_user_id, p_reaction)
    on conflict (fixture_id, tipper_id, user_id) do update set reaction = excluded.reaction
    returning created_at into v_created_at;
  end if;
  if v_created_at is null then
    return true;
  end if;

  v_day := (v_created_at at time zone 'Europe/Budapest')::date;
  select count(*) into v_count
    from public.tip_reactions
   where tipper_id = p_tipper_id
     and created_at >= v_day::timestamp at time zone 'Europe/Budapest'
     and created_at < (v_day + 1)::timestamp at time zone 'Europe/Budapest';
  if v_count = 0 then
    delete from public.user_events
     where user_id = p_tipper_id and type = 'tip_reactions' and payload ->> 'day' = v_day::text;
  else
    -- An already read row stays read: one notice a day is enough.
    insert into public.user_events (user_id, type, code, amount, payload)
    values (p_tipper_id, 'tip_reactions', 'received', v_count, jsonb_build_object('day', v_day))
    on conflict (user_id, (payload ->> 'day')) where type = 'tip_reactions'
    do update set amount = excluded.amount;
  end if;
  return true;
end;
$$;

-- Unfriending and blocking both delete the friendship.
create function public.delete_reactions_of_ended_friendship()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.status = 'accepted' then
    perform public.lock_user_pair(old.user_id, old.friend_id);
    delete from public.tip_reactions r
     where (r.user_id = old.user_id and r.tipper_id = old.friend_id)
        or (r.user_id = old.friend_id and r.tipper_id = old.user_id);
  end if;
  return null;
end;
$$;

create trigger friends_delete_reactions
  after delete on public.friends
  for each row execute function public.delete_reactions_of_ended_friendship();

-- ---------------------------------------------------------------------------
-- The caller's own switch
-- ---------------------------------------------------------------------------
create function public.get_tips_shared()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select v.tips = 'friends' from public.profile_visibility v where v.user_id = auth.uid()),
    true);
$$;

create function public.set_tips_shared(p_shared boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_tips text := case when p_shared then 'friends' else 'only_me' end;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  insert into public.profile_visibility (user_id, tips) values (auth.uid(), v_tips)
  on conflict (user_id) do update set tips = excluded.tips;
end;
$$;

revoke all on function
  public.feed_since(),
  public.tips_revealed(public.fixtures),
  public.friends_sharing_tips(uuid),
  public.tip_reaction_counts(bigint, uuid),
  public.tip_shares(bigint, timestamptz),
  public.delete_reactions_of_ended_friendship(),
  public.get_match_feed(integer),
  public.react_to_tip(bigint, uuid, text),
  public.get_tips_shared(),
  public.set_tips_shared(boolean)
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_match_feed(integer),
  public.react_to_tip(bigint, uuid, text),
  public.get_tips_shared(),
  public.set_tips_shared(boolean)
  to authenticated;
