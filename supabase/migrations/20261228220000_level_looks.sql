-- Every level gives something: frames with titles, colours for the frame, places
-- for pinned badges and reactions. The user chooses what to wear, and it is seen
-- wherever the avatar is. See docs/core_logic/xp_and_tasks.md.
--
-- Works with level_rewards_enabled. The levels have no end: further rewards are
-- new rows here, and past the last frame the level itself is on it.

create table public.level_rewards (
  kind text not null check (kind in ('frame', 'color', 'pin', 'reaction')),
  -- The app has the name and the picture of every code. A frame has a title too.
  code text not null check (code ~ '^[a-z0-9_]{2,40}$'),
  level integer not null check (level > 1),
  primary key (kind, code)
);

comment on table public.level_rewards is
  'What a level gives. Never TippCoin, and nothing of the paid package.';

insert into public.level_rewards (level, kind, code) values
  (2, 'pin', 'pin_1'),
  (3, 'frame', 'substitute'),
  (4, 'color', 'blue'),
  (5, 'frame', 'starter'),
  (6, 'color', 'orange'),
  (7, 'reaction', 'target'), (7, 'reaction', 'goal'), (7, 'reaction', 'gloves'),
  (8, 'color', 'purple'),
  (9, 'pin', 'pin_2'),
  (10, 'frame', 'captain'),
  (11, 'color', 'red'),
  (12, 'reaction', 'party'), (12, 'reaction', 'crown'),
  (13, 'color', 'teal'),
  (14, 'pin', 'pin_3'),
  (15, 'frame', 'playmaker'),
  (16, 'color', 'pink'),
  (17, 'reaction', 'rocket'), (17, 'reaction', 'hundred'),
  (18, 'color', 'silver'),
  (19, 'color', 'lime'),
  (20, 'frame', 'international'),
  (25, 'color', 'gold'),
  (30, 'frame', 'club_legend'),
  (35, 'reaction', 'goat'), (35, 'reaction', 'trophy'),
  (40, 'color', 'rainbow'),
  (45, 'reaction', 'unicorn'),
  (50, 'frame', 'hall_of_fame');

-- What the user chose. No row or null: the highest frame and title.
create table public.profile_looks (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  -- Codes of frames, or 'none'.
  frame text,
  title text,
  -- Null: the colour of the page.
  color text,
  badges text[] not null default '{}',
  updated_at timestamptz not null default now()
);

alter table public.level_rewards enable row level security;
alter table public.profile_looks enable row level security;
revoke all on table public.level_rewards, public.profile_looks
  from public, anon, authenticated, service_role;

create function public.has_level_reward(p_user_id uuid, p_kind text, p_code text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.setting_on_for('level_rewards_enabled', p_user_id)
     and exists (
       select 1 from public.level_rewards r
        where r.kind = p_kind and r.code = p_code
          and r.level <= public.xp_level(public.total_xp(p_user_id)));
$$;

-- What is on the user at this level. A choice above it does not count: the levels
-- can be recalculated.
--   {"level", "frame", "title", "stage", "plate", "color", "badges"}
-- Past the last frame it carries the level (plate), and its title is numbered
-- every ten levels (stage).
create function public.worn_look(p_user_id uuid, p_level integer)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with reached as (
    select r.kind, r.code, r.level from public.level_rewards r where r.level <= p_level
  ), top as (
    select r.code, r.level,
           not exists (select 1 from public.level_rewards x where x.kind = 'frame' and x.level > r.level) as is_last
      from reached r where r.kind = 'frame' order by r.level desc limit 1
  ), chosen as (
    select case when l.frame = 'none' then null
                else coalesce((select r.code from reached r where r.kind = 'frame' and r.code = l.frame),
                              (select code from top)) end as frame,
           case when l.title = 'none' then null
                else coalesce((select r.code from reached r where r.kind = 'frame' and r.code = l.title),
                              (select code from top)) end as title,
           (select r.code from reached r where r.kind = 'color' and r.code = l.color) as color,
           case when public.setting_on_for('badges_enabled', p_user_id) then array(
             select b.code
               from unnest(l.badges) with ordinality as b (code, place)
               join public.user_badges u on u.user_id = p_user_id and u.badge_code = b.code
              order by b.place
              limit (select count(*) from reached r where r.kind = 'pin'))
           else '{}' end as badges
      from (select p_user_id as id) me
      left join public.profile_looks l on l.user_id = me.id
  )
  select jsonb_build_object(
           'level', p_level,
           'frame', c.frame,
           'title', c.title,
           'stage', case when t.is_last and c.title = t.code then (p_level - t.level) / 10 + 1 end,
           'plate', case when t.is_last and c.frame = t.code and p_level > t.level then p_level end,
           'color', c.color,
           'badges', to_jsonb(c.badges))
    from chosen c left join top t on true;
$$;

-- By user id, for the avatars on the screen. Those are left out whose level the
-- caller may not see, like in get_profile().
create function public.get_looks(p_user_ids uuid[])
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
  if cardinality(p_user_ids) > 200 then
    raise exception 'too_many' using errcode = '22023';
  end if;
  if not public.setting_on_for('level_rewards_enabled', v_viewer) then
    return '{}';
  end if;
  return (
    select coalesce(jsonb_object_agg(x.id, public.worn_look(x.id, x.level)), '{}')
      from (
        select p.id, public.xp_level(public.total_xp(p.id)) as level
          -- The view leaves out blocked pairs.
          from public.public_profiles p
          left join public.profile_visibility v on v.user_id = p.id
         where p.id = any (p_user_ids)
           and (p.id = v_viewer
                or coalesce(v.stats, 'everyone') = 'everyone'
                or (v.stats = 'friends' and exists (
                      select 1 from public.friends f
                       where f.status = 'accepted'
                         and ((f.user_id = v_viewer and f.friend_id = p.id)
                           or (f.user_id = p.id and f.friend_id = v_viewer)))))
      ) x
     where x.level > 1);
end;
$$;

-- For choosing: {"level", "rewards": [{"level", "kind", "code"}], "badges": own
-- codes, "chosen": {"frame", "title", "color", "badges"}}. Null while switched off.
create function public.get_level_rewards()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not public.setting_on_for('level_rewards_enabled', v_user_id) then
    return null;
  end if;
  return jsonb_build_object(
    'level', public.xp_level(public.total_xp(v_user_id)),
    'rewards', (select jsonb_agg(jsonb_build_object('level', r.level, 'kind', r.kind, 'code', r.code)
                                 order by r.level, r.kind, r.code)
                  from public.level_rewards r),
    'badges', case when public.setting_on_for('badges_enabled', v_user_id) then
                (select coalesce(jsonb_agg(u.badge_code order by b.sort_order), '[]')
                   from public.user_badges u join public.badges b on b.code = u.badge_code
                  where u.user_id = v_user_id) else '[]' end,
    'chosen', (select jsonb_build_object('frame', l.frame, 'title', l.title, 'color', l.color,
                                         'badges', to_jsonb(coalesce(l.badges, '{}')))
                 from (select v_user_id as id) me
                 left join public.profile_looks l on l.user_id = me.id));
end;
$$;

-- Replaces every choice. Only what the user has reached.
create function public.set_look(p_frame text, p_title text, p_color text, p_badges text[])
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_level integer;
  v_badges text[] := coalesce(p_badges, '{}');
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not public.setting_on_for('level_rewards_enabled', v_user_id) then
    raise exception 'level_rewards_disabled' using errcode = '55000';
  end if;
  v_level := public.xp_level(public.total_xp(v_user_id));
  if exists (
       select 1 from (values ('frame', nullif(p_frame, 'none')), ('frame', nullif(p_title, 'none')), ('color', p_color))
                       as c (kind, code)
        where c.code is not null and not exists (
          select 1 from public.level_rewards r
           where r.kind = c.kind and r.code = c.code and r.level <= v_level))
     or cardinality(v_badges) > (
          select count(*) from public.level_rewards r where r.kind = 'pin' and r.level <= v_level)
     or cardinality(v_badges) <> (
          select count(*) from public.user_badges u
           where u.user_id = v_user_id and u.badge_code = any (v_badges)) then
    raise exception 'not_reached' using errcode = '22023';
  end if;
  insert into public.profile_looks as l (user_id, frame, title, color, badges)
  values (v_user_id, p_frame, p_title, p_color, v_badges)
  on conflict (user_id) do update
    set frame = excluded.frame, title = excluded.title, color = excluded.color,
        badges = excluded.badges, updated_at = now();
end;
$$;

-- An event for a new level. A failure must not stop what gave the XP.
create function public.tell_level_up()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.user_events (user_id, type, code, amount)
  select x.user_id, 'level_up', 'reached', x.level
    from (select g.user_id, public.xp_level(t.total) as level, public.xp_level(t.total - g.amount) as earlier
            from (select a.user_id, sum(a.amount)::bigint as amount from added a group by a.user_id) g
            cross join lateral (select public.total_xp(g.user_id) as total) t) x
   where x.level > x.earlier and public.setting_on_for('level_rewards_enabled', x.user_id);
  return null;
exception when others then
  raise warning 'tell_level_up failed: %', sqlerrm;
  return null;
end;
$$;

create trigger xp_ledger_level_up
  after insert on public.xp_ledger
  referencing new table as added
  for each statement execute function public.tell_level_up();

-- ---------------------------------------------------------------------------
-- Reactions
-- ---------------------------------------------------------------------------
-- What may be sent is checked in react_to_tip().
alter table public.tip_reactions
  drop constraint tip_reactions_reaction_check,
  add constraint tip_reactions_reaction_check check (reaction ~ '^[a-z0-9_]{2,40}$');

-- The same as before, with the reactions of the levels.
create or replace function public.react_to_tip(p_fixture_id bigint, p_tipper_id uuid, p_reaction text)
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
  if p_reaction not in ('clap', 'sweat', 'fire', 'shock')
     and not public.has_level_reward(v_user_id, 'reaction', p_reaction) then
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

revoke all on function
  public.has_level_reward(uuid, text, text),
  public.worn_look(uuid, integer),
  public.get_looks(uuid[]),
  public.get_level_rewards(),
  public.set_look(text, text, text, text[]),
  public.tell_level_up()
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_looks(uuid[]),
  public.get_level_rewards(),
  public.set_look(text, text, text, text[])
  to authenticated;
