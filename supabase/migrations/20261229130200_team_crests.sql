-- Crests for the teams of friends, bought in the shop by any member for the whole
-- team. Contract is verified by supabase/sql_checks/team_crests_checks.sql.
-- See docs/core_logic/shop.md.

alter table public.shop_items drop constraint shop_items_kind_check;
alter table public.shop_items add constraint shop_items_kind_check
  check (kind in ('phrases', 'celebration', 'challenge_card', 'team_crest'));

insert into public.shop_items (sort_order, kind, price, code) values
  (31, 'team_crest', 15, 'crest_fire'),
  (32, 'team_crest', 15, 'crest_bolt'),
  (33, 'team_crest', 15, 'crest_paw'),
  (34, 'team_crest', 15, 'crest_rocket'),
  (35, 'team_crest', 15, 'crest_anchor');

create table public.team_items (
  team_id uuid not null references public.teams (id) on delete cascade,
  item_code text not null references public.shop_items (code),
  -- Stays with the team after the buyer has left or deleted the account.
  bought_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (team_id, item_code)
);
create index team_items_item_code_idx on public.team_items (item_code);
create index team_items_bought_by_idx on public.team_items (bought_by);

alter table public.team_items enable row level security;
revoke all on table public.team_items from public, anon, authenticated, service_role;

-- Null: the plain one, which every team has.
alter table public.teams
  add column crest text,
  add constraint teams_crest_owned foreign key (id, crest) references public.team_items (team_id, item_code);

-- The membership of the user in a team, null without one and while there are no teams.
create function public.shop_team(p_user_id uuid)
returns public.team_members
language sql
stable
security definer
set search_path = ''
as $$
  select m from public.team_members m
   where m.user_id = p_user_id and m.left_at is null
     and public.setting_on_for('teams_enabled', p_user_id);
$$;
revoke all on function public.shop_team(uuid) from public, anon, authenticated, service_role;

-- New: the crests of the team, and "can_use".
create or replace function public.get_shop()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_me public.team_members;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not public.setting_on_for('shop_enabled', v_user_id) then
    return null;
  end if;
  perform public.award_shop_points(v_user_id);
  v_me := public.shop_team(v_user_id);
  return jsonb_build_object(
    'balance', public.shop_balance(v_user_id),
    'game_points', public.app_setting('shop_game_points'),
    'win_points', public.app_setting('shop_win_points'),
    'week', (
      select jsonb_build_object(
               'challenges', count(*) filter (where l.type = 'challenge'),
               'max_challenges', public.app_setting('shop_challenges_per_week'),
               'max_same_friend', public.app_setting('shop_same_friend_per_week'),
               'machine', count(*) filter (where l.type = 'machine'),
               'max_machine', public.app_setting('shop_machine_per_week'))
        from public.period_bounds('week', now()) b
        left join public.shop_ledger l
          on l.user_id = v_user_id and l.game_at >= b.starts_at and l.game_at < b.ends_at),
    'items', (
      select coalesce(jsonb_agg(
               jsonb_build_object(
                 'code', i.code,
                 'kind', i.kind,
                 'price', i.price,
                 'is_owned', u.item_code is not null or o.item_code is not null,
                 'is_used', coalesce(i.code in (s.celebration, s.challenge_card, t.crest), false),
                 -- Only the captain changes what the team shows.
                 'can_use', i.kind <> 'phrases' and (i.kind <> 'team_crest' or v_me.is_captain))
               order by i.sort_order, i.code), '[]'::jsonb)
        from public.shop_items i
        left join public.user_items u on u.user_id = v_user_id and u.item_code = i.code
        left join public.shop_looks s on s.user_id = v_user_id
        left join public.teams t on t.id = v_me.team_id
        left join public.team_items o on o.team_id = v_me.team_id and o.item_code = i.code
       -- Something taken out of the shop stays with those who have it.
       where (i.is_enabled or u.item_code is not null or o.item_code is not null)
         and (i.kind <> 'team_crest' or v_me.team_id is not null)));
end;
$$;

-- New: the crest of the team, for its captain.
create or replace function public.use_shop_item(p_kind text, p_code text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_me public.team_members;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_kind = 'team_crest' then
    v_me := public.shop_team(v_user_id);
    if v_me.is_captain is not true
       or (p_code is not null and not exists (
         select 1 from public.team_items where team_id = v_me.team_id and item_code = p_code)) then
      raise exception 'invalid_item' using errcode = '22023';
    end if;
    update public.teams set crest = p_code where id = v_me.team_id;
    return;
  end if;
  if p_kind is null or p_kind not in ('celebration', 'challenge_card')
     or (p_code is not null and not exists (
       select 1 from public.user_items u join public.shop_items i on i.code = u.item_code
        where u.user_id = v_user_id and i.code = p_code and i.kind = p_kind)) then
    raise exception 'invalid_item' using errcode = '22023';
  end if;
  insert into public.shop_looks (user_id) values (v_user_id) on conflict do nothing;
  update public.shop_looks
     set celebration = case when p_kind = 'celebration' then p_code else celebration end,
         challenge_card = case when p_kind = 'challenge_card' then p_code else challenge_card end
   where user_id = v_user_id;
end;
$$;

-- New: a crest goes to the team of the buyer.
create or replace function public.buy_shop_item(p_code text, p_price integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_item public.shop_items;
  v_me public.team_members;
  v_balance integer;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not public.setting_on_for('shop_enabled', v_user_id) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;

  perform public.lock_shop_points(v_user_id);
  v_balance := public.shop_balance(v_user_id);
  if exists (select 1 from public.user_items where user_id = v_user_id and item_code = p_code) then
    return jsonb_build_object('status', 'bought', 'balance', v_balance);
  end if;
  select * into v_item from public.shop_items where code = p_code;
  if v_item.kind = 'team_crest' then
    v_me := public.shop_team(v_user_id);
    -- Two members cannot pay for the same crest.
    perform 1 from public.teams where id = v_me.team_id for update;
    if exists (select 1 from public.team_items where team_id = v_me.team_id and item_code = p_code) then
      return jsonb_build_object('status', 'bought', 'balance', v_balance);
    end if;
  end if;
  if v_item.is_enabled is not true or (v_item.kind = 'team_crest' and v_me.team_id is null) then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_found');
  end if;
  if v_item.price is distinct from p_price then
    return jsonb_build_object('status', 'rejected', 'reason', 'price_changed', 'price', v_item.price);
  end if;
  if v_balance < v_item.price then
    return jsonb_build_object('status', 'rejected', 'reason', 'not_enough', 'balance', v_balance);
  end if;

  if v_item.kind = 'team_crest' then
    perform public.post_shop_points(v_user_id, 'purchase', -v_item.price, v_item.code || ':' || v_me.team_id);
    insert into public.team_items (team_id, item_code, bought_by) values (v_me.team_id, v_item.code, v_user_id);
    -- The captain can change it later.
    update public.teams set crest = v_item.code
     where id = v_me.team_id and (crest is null or v_me.is_captain);
    return jsonb_build_object('status', 'bought', 'balance', v_balance - v_item.price);
  end if;

  perform public.post_shop_points(v_user_id, 'purchase', -v_item.price, v_item.code);
  insert into public.user_items (user_id, item_code) values (v_user_id, v_item.code);
  -- The latest is what the user wants to show.
  if v_item.kind in ('celebration', 'challenge_card') then
    perform public.use_shop_item(v_item.kind, v_item.code);
  end if;
  return jsonb_build_object('status', 'bought', 'balance', v_balance - v_item.price);
end;
$$;

-- New: crest.
create or replace function public.team_to_json(p_team_id uuid, p_viewer uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', t.id,
    'name', t.name,
    'crest', t.crest,
    'is_captain', me.is_captain,
    'max_members', public.app_setting('team_max_members'),
    'members', (
      select jsonb_agg(
               jsonb_build_object(
                 'member_id', m.id,
                 'user_id', p.id,
                 'nickname', p.nickname,
                 'avatar_key', p.avatar_key,
                 'is_me', m.id = me.id,
                 'is_captain', m.is_captain,
                 'is_resting', public.last_active_at(m.user_id) < public.team_idle_limit())
               order by m.is_captain desc, m.joined_at, m.id)
        from public.team_members m
        -- The view leaves out blocked pairs.
        left join public.public_profiles p on p.id = m.user_id
       where m.team_id = t.id and m.left_at is null),
    'record', (
      select jsonb_build_object(
               'won', count(*) filter (where x.result = 'won'),
               'draw', count(*) filter (where x.result = 'draw'),
               'lost', count(*) filter (where x.result = 'lost'),
               'latest', coalesce(jsonb_agg(x.result order by x.week desc) filter (where x.n <= 5), '[]'::jsonb))
        from (
          select r.week,
                 case when w.winner_side is null then 'draw'
                      when w.winner_side = s.side then 'won' else 'lost' end as result,
                 row_number() over (order by r.week desc) as n
            from public.team_match_sides s
            join public.team_matches w on w.id = s.match_id and w.finished_at is not null
            join public.team_rounds r on r.id = s.round_id
           where s.team_id = t.id) x)
  )
  from public.teams t
  join public.team_members me
    on me.team_id = t.id and me.user_id = p_viewer and me.left_at is null
  where t.id = p_team_id;
$$;

-- New: opponent_crest.
create or replace function public.team_match_result(p_match public.team_matches, p_team_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'round_id', p_match.round_id,
    'week', r.week,
    'closed_at', p_match.finished_at,
    'my_points', case when p_match.finished_at is null then mine.points else me.points end,
    'their_points', case
      when p_match.finished_at is not null then coalesce(them.points, p_match.field_points)
      when them.team_id is not null then theirs.points else field.points end,
    -- A team that ended has no name.
    'opponent_kind', case when them.team_id is not null then 'team'
                          else coalesce(p_match.field_kind, field.kind) end,
    'opponent_name', t.name,
    'opponent_crest', t.crest,
    'result', case when p_match.finished_at is not null then
      case when p_match.winner_side is null then 'draw'
           when p_match.winner_side = me.side then 'won' else 'lost' end end)
  from public.team_match_sides me
  join public.team_rounds r on r.id = me.round_id
  left join public.team_match_sides them on them.match_id = me.match_id and them.side <> me.side
  left join public.teams t on t.id = them.team_id
  cross join lateral public.team_points(me.round_id, me.team_id) mine
  left join lateral public.team_points(me.round_id, them.team_id) theirs on them.team_id is not null
  left join lateral public.team_opponent_points(me.round_id, me.team_id) field on them.team_id is null
  where me.match_id = p_match.id and me.team_id = p_team_id;
$$;
