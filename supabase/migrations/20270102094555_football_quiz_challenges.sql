insert into public.app_settings (key, value, min_value, max_value, description, tester_mode)
values
  ('football_quiz_challenges_enabled', 0, 0, 2, 'Focikvíz: baráti kihívás', true),
  ('football_quiz_answer_hours', 24, 1, 168, 'Focikvíz: a kihívás határideje órákban', false)
on conflict (key) do nothing;

create table football_quiz.games (
  id uuid primary key default gen_random_uuid(),
  created_by uuid not null references auth.users on delete cascade,
  request_id uuid not null,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null,
  closed_at timestamptz,
  status text not null default 'open' check (status in ('open', 'finished', 'expired')),
  questions jsonb not null check (jsonb_array_length(questions) = 5),
  unique (created_by, request_id)
);

create table football_quiz.players (
  game_id uuid not null references football_quiz.games on delete cascade,
  user_id uuid not null references auth.users on delete cascade,
  status text not null check (status in ('invited', 'playing', 'done', 'declined', 'missed')),
  guesses integer[] not null default '{}' check (cardinality(guesses) <= 5),
  score integer not null default 0 check (score between 0 and 5),
  xp integer not null default 0,
  primary key (game_id, user_id)
);

create index football_quiz_players_user_idx on football_quiz.players (user_id);
create index football_quiz_games_expiry_idx on football_quiz.games (expires_at) where status = 'open';
create index football_quiz_games_closed_idx on football_quiz.games (closed_at) where status = 'finished';

alter table football_quiz.games enable row level security;
alter table football_quiz.players enable row level security;
revoke all on football_quiz.games, football_quiz.players from public, anon, authenticated, service_role;

create function football_quiz.can_play(p_user uuid)
returns boolean language sql stable set search_path = '' as $$
  select p_user is not null and not public.is_suspended(p_user)
    and public.setting_on_for('football_quiz_enabled', p_user)
    and public.setting_on_for('football_quiz_challenges_enabled', p_user);
$$;

create function football_quiz.challenge_player()
returns uuid language plpgsql stable set search_path = '' as $$
begin
  if not football_quiz.can_play(auth.uid()) then
    raise exception 'quiz_disabled' using errcode = '42501';
  end if;
  return auth.uid();
end;
$$;

create function football_quiz.challenge_event(p_user uuid, p_game uuid, p_code text, p_xp int default 0)
returns void language sql set search_path = '' as $$
  insert into public.user_events (user_id, type, code, amount, payload)
  values (p_user, 'football_quiz', p_code, nullif(p_xp, 0), jsonb_build_object('game_id', p_game));
$$;

create function football_quiz.delete_events()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  delete from public.user_events where type = 'football_quiz' and payload->>'game_id' = old.id::text;
  return null;
end;
$$;
create trigger football_quiz_delete_events after delete on football_quiz.games
for each row execute function football_quiz.delete_events();

create function football_quiz.remove_blocked_games()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  delete from football_quiz.games g
   where g.status = 'open'
     and exists (select 1 from football_quiz.players p where p.game_id = g.id and p.user_id = new.blocker_id)
     and exists (select 1 from football_quiz.players p where p.game_id = g.id and p.user_id = new.blocked_id);
  return null;
end;
$$;
create trigger blocks_delete_open_football_quiz after insert on public.blocks
for each row execute function football_quiz.remove_blocked_games();

-- Called with the game row locked. Keep the question solutions private until close.
create function football_quiz.finish_challenge(p_game football_quiz.games)
returns football_quiz.games language plpgsql set search_path = '' as $$
declare
  player football_quiz.players;
  finished int;
  leaders int;
  top_score int;
  awarded_xp int;
begin
  if p_game.status <> 'open' then return p_game; end if;
  if p_game.expires_at <= clock_timestamp() then
    update football_quiz.players set status = 'missed'
     where game_id = p_game.id and status in ('invited', 'playing');
  elsif exists (
    select 1 from football_quiz.players where game_id = p_game.id and status in ('invited', 'playing')
  ) then
    return p_game;
  end if;

  select count(*), max(score) into finished, top_score from football_quiz.players
   where game_id = p_game.id and status = 'done';
  select count(*) into leaders from football_quiz.players
   where game_id = p_game.id and status = 'done' and score = top_score;

  update football_quiz.games set status = case when finished >= 2 then 'finished' else 'expired' end,
      closed_at = least(clock_timestamp(), expires_at)
    where id = p_game.id returning * into p_game;
  delete from public.user_events where type = 'football_quiz' and code = 'invited'
    and payload->>'game_id' = p_game.id::text;

  for player in select * from football_quiz.players
                 where game_id = p_game.id and status in ('done', 'missed') order by user_id
  loop
    awarded_xp := 0;
    if finished >= 2 and player.status = 'done' and leaders = 1 and player.score = top_score
       and public.app_setting('penalty_first_win_xp') > 0 then
      insert into public.xp_ledger (user_id, source, reference_id, amount)
      values (player.user_id, 'penalty', 'first_win:' || public.game_day(p_game.closed_at),
              public.app_setting('penalty_first_win_xp'))
      on conflict do nothing returning amount into awarded_xp;
      awarded_xp := coalesce(awarded_xp, 0);
      update football_quiz.players set xp = awarded_xp
       where game_id = p_game.id and user_id = player.user_id;
    end if;
    perform football_quiz.challenge_event(player.user_id, p_game.id, case
      when finished < 2 or player.status = 'missed' then 'expired'
      when player.score < top_score then 'lost'
      when leaders > 1 then 'draw'
      else 'won' end, awarded_xp);
  end loop;
  return p_game;
end;
$$;

create function football_quiz.close_challenges()
returns void language plpgsql set search_path = '' as $$
declare game football_quiz.games;
begin
  for game in select * from football_quiz.games
     where status = 'open' and expires_at <= now() order by expires_at, id limit 200 for update skip locked
  loop
    perform football_quiz.finish_challenge(game);
  end loop;
end;
$$;

create function football_quiz.game_summary(p_game football_quiz.games, p_user uuid)
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'id', p_game.id, 'created_by', p_game.created_by, 'status', p_game.status,
    'created_at', p_game.created_at, 'expires_at', p_game.expires_at, 'closed_at', p_game.closed_at,
    'me', p_user, 'players', (
      select jsonb_agg(jsonb_build_object('id', p.user_id, 'nickname', profile.nickname,
               'avatar_key', profile.avatar_key, 'status', p.status,
               'score', case when p_game.status = 'finished' and p.status = 'done' then p.score end,
               'xp', case when p.user_id = p_user and p_game.status = 'finished' then p.xp end)
             order by case when p_game.status = 'finished' and p.status = 'done' then p.score end desc nulls last,
                      p.user_id)
        from football_quiz.players p left join public.public_profiles profile on profile.id = p.user_id
       where p.game_id = p_game.id));
$$;

create function public.get_football_quiz_challenge_options()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare player uuid := football_quiz.challenge_player();
begin
  return jsonb_build_object(
    'hours', public.app_setting('football_quiz_answer_hours'),
    'friends', coalesce((
      select jsonb_agg(jsonb_build_object('id', p.id, 'nickname', p.nickname, 'avatar_key', p.avatar_key,
                                        'is_here', h.is_here) order by h.is_here desc, lower(p.nickname))
      from public.friends f join public.public_profiles p
        on p.id = case when f.user_id = player then f.friend_id else f.user_id end
      cross join lateral (select public.is_player_here(p.id) as is_here) h
      where player in (f.user_id, f.friend_id) and f.status = 'accepted' and football_quiz.can_play(p.id)
    ), '[]'::jsonb));
end;
$$;

create function public.get_football_quiz_challenges()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare player uuid := football_quiz.challenge_player();
begin
  return coalesce((
    select jsonb_agg(football_quiz.game_summary(g, player) order by g.closed_at desc nulls first, g.created_at desc)
      from (
        select g.* from football_quiz.players p join football_quiz.games g on g.id = p.game_id
         where p.user_id = player and p.status <> 'declined'
         order by g.closed_at desc nulls first, g.created_at desc limit 100
      ) g
  ), '[]'::jsonb);
end;
$$;

create function public.start_football_quiz_challenge(p_request_id uuid, p_friends uuid[])
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  viewer_id uuid := football_quiz.challenge_player();
  game football_quiz.games;
  friend uuid;
  pair record;
  friends uuid[];
  pack jsonb;
begin
  select array_agg(distinct id order by id) into friends from unnest(p_friends) f(id) where id is not null;
  if p_request_id is null or coalesce(cardinality(friends), 0) not between 1 and 7 or viewer_id = any(friends) then
    return jsonb_build_object('reason', 'not_friends');
  end if;

  perform pg_advisory_xact_lock(hashtext('football_quiz_challenge'), hashtext(viewer_id::text));
  select * into game from football_quiz.games where created_by = viewer_id and request_id = p_request_id;
  if found then return jsonb_build_object('id', game.id); end if;

  -- Check every pair, including two guests. A concurrent block either wins
  -- this lock or removes the open game through its trigger after we commit.
  for pair in
    select l.id as first_id, r.id as second_id
    from unnest(array_append(friends, viewer_id)) l(id)
    cross join unnest(array_append(friends, viewer_id)) r(id)
    where l.id < r.id order by l.id, r.id
  loop
    perform public.lock_user_pair(pair.first_id, pair.second_id);
    if exists (
      select 1 from public.blocks b
       where (b.blocker_id, b.blocked_id) in ((pair.first_id, pair.second_id), (pair.second_id, pair.first_id))
    ) then return jsonb_build_object('reason', 'not_friends'); end if;
  end loop;

  foreach friend in array friends loop
    if not football_quiz.can_play(friend) or not exists (
      select 1 from public.friends f where f.status = 'accepted'
       and ((f.user_id = viewer_id and f.friend_id = friend) or (f.friend_id = viewer_id and f.user_id = friend))
    ) then return jsonb_build_object('reason', 'not_friends'); end if;
    if exists (
      select 1 from football_quiz.games g join football_quiz.players p on p.game_id = g.id
       where g.created_by = viewer_id and p.user_id = friend and p.status = 'invited'
        and g.status = 'open' and g.expires_at > now()
    ) then return jsonb_build_object('reason', 'already_open'); end if;
    if (
      select count(*) from football_quiz.games g join football_quiz.players p on p.game_id = g.id
       where g.created_by = viewer_id and p.user_id = friend and p.status = 'declined'
         and g.created_at > now() - interval '2 days'
         and public.game_day(g.created_at) = public.game_day(now())
    ) >= public.app_setting('penalty_refusals_per_friend') then
      return jsonb_build_object('reason', 'declined_today');
    end if;
  end loop;

  -- Draw once for everyone. Prefer questions none of the participants have seen.
  select jsonb_agg(jsonb_build_object('id', q.id, 'translations', q.translations,
      'correct', q.correct, 'order', (select jsonb_agg(i order by random())
        from generate_series(0, 3) i where q.id is not null)) order by random())
  into pack from (
    select q.* from football_quiz.questions q where q.active
     order by (select max(s.answered_at) from football_quiz.seen s
                where s.question = q.id and (s.player = viewer_id or s.player = any(friends))) nulls first,
              random()
     limit 5
  ) q;
  if coalesce(jsonb_array_length(pack), 0) < 5 then return jsonb_build_object('reason', 'no_data'); end if;

  insert into football_quiz.games (created_by, request_id, expires_at, questions)
  values (viewer_id, p_request_id, now() + make_interval(hours => public.app_setting('football_quiz_answer_hours')), pack)
  returning * into game;
  insert into football_quiz.players (game_id, user_id, status) values (game.id, viewer_id, 'playing');
  insert into football_quiz.players (game_id, user_id, status)
  select game.id, id, 'invited' from unnest(friends) f(id);
  foreach friend in array friends loop
    perform football_quiz.challenge_event(friend, game.id, 'invited');
  end loop;
  return jsonb_build_object('id', game.id);
end;
$$;

-- Reading also closes an expired game, so the UI does not depend on the cron delay.
create function public.play_football_quiz_challenge(
  p_game uuid, p_language text, p_action text default 'read', p_position int default null, p_choice int default null
)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  viewer_id uuid := football_quiz.challenge_player();
  game football_quiz.games;
  entry football_quiz.players;
  slot integer;
  question jsonb;
  correct_index integer;
  output jsonb;
begin
  if p_language is null or p_language not in ('en', 'hu')
      or p_action is null or p_action not in ('read', 'accept', 'decline', 'answer') then
    raise exception 'quiz_invalid_action' using errcode = '22023';
  end if;
  select g.* into game from football_quiz.games g join football_quiz.players p on g.id = p.game_id
   where g.id = p_game and p.user_id = viewer_id for update of g;
  if not found then return null; end if;
  game := football_quiz.finish_challenge(game);
  select * into strict entry from football_quiz.players where game_id = p_game and user_id = viewer_id;

  if game.status = 'open' then
    if entry.status = 'invited' and p_action in ('accept', 'decline') then
      update football_quiz.players set status = case when p_action = 'accept' then 'playing' else 'declined' end
       where game_id = p_game and user_id = viewer_id returning * into entry;
      update public.user_events set read_at = now() where type = 'football_quiz' and user_id = viewer_id
        and payload->>'game_id' = p_game::text and code = 'invited' and read_at is null;
    elsif p_action = 'answer' and entry.status = 'playing' then
      slot := cardinality(entry.guesses);
      -- A retried or competing answer cannot change the originally stored choice.
      if p_position is not distinct from slot and p_choice between 0 and 3 then
        question := game.questions->slot;
        select (ordinal - 1)::integer into strict correct_index
          from jsonb_array_elements_text(question->'order') with ordinality as options(idx, ordinal)
         where idx = question->>'correct';
        update football_quiz.players set guesses = array_append(guesses, p_choice),
          score = score + (p_choice = correct_index)::integer,
          status = case when slot = 4 then 'done' else 'playing' end
         where game_id = p_game and user_id = viewer_id returning * into entry;
        insert into football_quiz.seen (player, question, answered_at)
        values (viewer_id, question->>'id', now())
        on conflict on constraint seen_pkey do update set answered_at = excluded.answered_at;
      end if;
    end if;
    game := football_quiz.finish_challenge(game);
  end if;

  output := football_quiz.game_summary(game, viewer_id)
    || jsonb_build_object('answered', cardinality(entry.guesses));
  if game.status = 'open' and entry.status = 'playing' then
    slot := cardinality(entry.guesses);
    question := game.questions->slot;
    output := output || jsonb_build_object('question',
      jsonb_build_object('prompt', question->'translations'->p_language->'prompt',
        'options', (select jsonb_agg(question->'translations'->p_language->'options'->(idx::integer) order by ordinal)
          from jsonb_array_elements_text(question->'order') with ordinality as o(idx, ordinal))));
  elsif game.status = 'finished' and entry.status = 'done' then
    output := output || jsonb_build_object('review', (
      select jsonb_agg(jsonb_build_object('prompt', q.item->'translations'->p_language->'prompt',
        'explanation', q.item->'translations'->p_language->'explanation',
        'choice', entry.guesses[q.pos::integer],
        'correct', (select (o.ordinal - 1)::integer
          from jsonb_array_elements_text(q.item->'order') with ordinality as o(idx, ordinal)
          where o.idx = q.item->>'correct'),
        'options', (select jsonb_agg(q.item->'translations'->p_language->'options'->(o.idx::int) order by o.ordinal)
          from jsonb_array_elements_text(q.item->'order') with ordinality as o(idx, ordinal))) order by q.pos)
      from jsonb_array_elements(game.questions) with ordinality as q(item, pos)));
  end if;
  return output;
end;
$$;

revoke all on function public.get_football_quiz_challenge_options(), public.get_football_quiz_challenges(),
  public.start_football_quiz_challenge(uuid, uuid[]),
  public.play_football_quiz_challenge(uuid, text, text, int, int) from public, anon, authenticated, service_role;
grant execute on function public.get_football_quiz_challenge_options(), public.get_football_quiz_challenges(),
  public.start_football_quiz_challenge(uuid, uuid[]),
  public.play_football_quiz_challenge(uuid, text, text, int, int) to authenticated;
revoke all on function football_quiz.can_play(uuid), football_quiz.challenge_player(),
  football_quiz.challenge_event(uuid, uuid, text, int), football_quiz.delete_events(),
  football_quiz.remove_blocked_games(), football_quiz.finish_challenge(football_quiz.games),
  football_quiz.close_challenges(), football_quiz.game_summary(football_quiz.games, uuid)
  from public, anon, authenticated, service_role;

select cron.schedule('close-football-quiz-challenges', '* * * * *', 'select football_quiz.close_challenges()');

-- Keep the existing RPCs for older releases. The new mode disables solo rounds for its players.
create or replace function football_quiz.require_player(p_language text)
returns uuid
language plpgsql
set search_path = ''
as $$
declare
  player_id uuid := auth.uid();
begin
  if player_id is null or public.is_suspended(player_id)
     or public.app_setting('football_quiz_enabled') <> 1
     or public.setting_on_for('football_quiz_challenges_enabled', player_id) then
    raise exception 'quiz_disabled' using errcode = '42501';
  end if;
  if p_language is null or p_language not in ('en', 'hu') then
    raise exception 'quiz_invalid_language' using errcode = '22023';
  end if;
  return player_id;
end;
$$;

create or replace function public.report_presence()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if public.app_setting('penalty_duels_enabled') = 1 or public.app_setting('more_less_enabled') = 1
     or public.app_setting('card_battle_enabled') = 1 or football_quiz.can_play(auth.uid()) then
    perform public.see_player(auth.uid());
  end if;
end;
$$;

-- The quiz joins the existing weekly pool and chronological award pass.
alter table public.shop_ledger drop constraint shop_ledger_type_sign;
alter table public.shop_ledger add constraint shop_ledger_type_sign check (
  case
    when type in ('challenge', 'team_match', 'machine', 'penalty', 'more_less', 'card_battle', 'football_quiz')
      then amount > 0 and game_at is not null
    when type in ('purchase', 'rescue') then amount < 0 and game_at is null
    when type = 'adjustment' then amount <> 0 and game_at is null
    else false
  end);



create or replace function public.shop_limit_reached(
  p_user_id uuid, p_type text, p_at timestamptz, p_opponent_id uuid default null
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  with games as (
    select l.reference_id
      from public.shop_ledger l
      cross join lateral public.period_bounds('week', p_at) b
     where l.user_id = p_user_id
       -- The quick games share one limit.
       and (l.type = p_type or l.type in ('penalty', 'more_less', 'card_battle', 'football_quiz')
                                and p_type in ('penalty', 'more_less', 'card_battle', 'football_quiz'))
       and l.game_at >= b.starts_at and l.game_at < b.ends_at
  )
  select case p_type
    when 'challenge' then
      (select count(*) from games) >= public.app_setting('shop_challenges_per_week')
      or (select count(*) from games g
            join public.challenge_participants p
              on p.challenge_id = g.reference_id::uuid and p.user_id = p_opponent_id)
         >= public.app_setting('shop_same_friend_per_week')
    when 'machine' then
      (select count(*) from games) >= public.app_setting('shop_machine_per_week')
    when 'penalty' then
      (select count(*) from games) >= public.app_setting('shop_penalties_per_week')
    when 'more_less' then
      (select count(*) from games) >= public.app_setting('shop_penalties_per_week')
    when 'card_battle' then
      (select count(*) from games) >= public.app_setting('shop_penalties_per_week')
    when 'football_quiz' then
      (select count(*) from games) >= public.app_setting('shop_penalties_per_week')
    -- There is one a week.
    else false
  end;
$$;

create or replace function public.award_shop_points(p_user_id uuid default null)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_game record;
  v_points integer;
  v_count integer := 0;
begin
  if public.app_setting('shop_enabled') <> 1 then
    return 0;
  end if;

  for v_game in
    select g.*
      from (
        select p.user_id, 'challenge' as type, c.id::text as reference_id, c.closed_at as ended_at,
               coalesce(c.winner_side = p.side, false) as is_won, o.user_id as opponent_id
          from public.challenges c
          join public.challenge_participants p on p.challenge_id = c.id
          join public.challenge_participants o on o.challenge_id = c.id and o.side <> p.side
         where c.status = 'finished' and c.closed_at > now() - interval '2 days'
           -- Nothing was played when every match was void.
           and exists (select 1 from public.challenge_fixtures f
                        where f.challenge_id = c.id and f.result <> 'void')
        union all
        select e.user_id, 'team_match', m.round_id::text, m.finished_at,
               coalesce(m.winner_side = s.side, false), null
          from public.team_matches m
          join public.team_match_sides s on s.match_id = m.id
          join public.team_entries e on e.round_id = m.round_id and e.team_id = s.team_id
         where m.finished_at > now() - interval '2 days'
           and exists (select 1 from public.team_round_fixtures f
                        where f.round_id = m.round_id and f.result <> 'void')
        union all
        select e.user_id, 'machine', r.id::text, r.finished_at, coalesce(e.result = 'won', false), null
          from public.machine_rounds r
          join public.machine_entries e on e.round_id = r.id
         where r.finished_at > now() - interval '2 days'
           and exists (select 1 from public.machine_round_fixtures f
                        where f.round_id = r.id and f.result <> 'void')
        union all
        select s.user_id, 'penalty', d.id::text, d.closed_at, false, null
          from public.penalty_duels d
          cross join lateral (values (d.created_by), (d.opponent_id)) as s(user_id)
         where d.status = 'finished' and d.closed_at > now() - interval '2 days' and s.user_id is not null
        union all
        select p.user_id, 'more_less', g.id::text, g.closed_at, false, null
          from public.more_less_games g
          join public.more_less_players p on p.game_id = g.id and p.status = 'done'
         where g.status = 'finished' and g.closed_at > now() - interval '2 days' and p.user_id is not null
        union all
        select s.user_id, 'card_battle', b.id::text, b.closed_at, false, null
          from public.card_battles b
          cross join lateral (values (1, b.created_by), (2, b.opponent_id)) as s(side, user_id)
         where b.status = 'finished' and b.closed_at > now() - interval '2 days' and s.user_id is not null
           -- Not for who left it.
           and (not b.is_timed_out or b.winner_side = s.side)
        union all
        select p.user_id, 'football_quiz', g.id::text, g.closed_at, false, null
          from football_quiz.games g
          join football_quiz.players p on p.game_id = g.id and p.status = 'done'
         where g.status = 'finished' and g.closed_at > now() - interval '2 days'
      ) g
     where (p_user_id is null or g.user_id = p_user_id)
       and public.setting_on_for('shop_enabled', g.user_id)
       and not exists (
         select 1 from public.shop_ledger l
          where l.user_id = g.user_id and l.type = g.type and l.reference_id = g.reference_id)
     -- Always in the same order, so that parallel runs cannot block each other.
     order by g.user_id, g.ended_at, g.reference_id
  loop
    -- A quick game only takes minutes, so a win is worth nothing more.
    v_points := case when v_game.type in ('penalty', 'more_less', 'card_battle', 'football_quiz')
                       then public.app_setting('shop_penalty_points')
                     else public.app_setting('shop_game_points')
                          + case when v_game.is_won then public.app_setting('shop_win_points') else 0 end end;
    continue when v_points = 0;
    perform public.lock_shop_points(v_game.user_id);
    continue when public.shop_limit_reached(
      v_game.user_id, v_game.type, v_game.ended_at, v_game.opponent_id);
    if public.post_shop_points(
         v_game.user_id, v_game.type, v_points, v_game.reference_id, v_game.ended_at) then
      v_count := v_count + 1;
    end if;
  end loop;
  return v_count;
end;
$$;

create or replace function public.get_shop()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_me public.team_members;
  v_season record;
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not public.setting_on_for('shop_enabled', v_user_id) then
    return null;
  end if;
  perform public.award_shop_points(v_user_id);
  v_me := public.shop_team(v_user_id);
  select * into v_season from public.shop_season_days(now()) d where d.is_running
   order by d.starts_on desc, d.code limit 1;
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
               'max_machine', public.app_setting('shop_machine_per_week'),
               'penalties', count(*) filter (where l.type in ('penalty', 'more_less', 'card_battle', 'football_quiz')),
               -- Null for who cannot play them.
               'max_penalties', case when public.app_setting('penalty_duels_enabled') = 1
                                           or public.app_setting('more_less_enabled') = 1
                                           or public.app_setting('card_battle_enabled') = 1
                                           or football_quiz.can_play(v_user_id)
                 then public.app_setting('shop_penalties_per_week') end)
        from public.period_bounds('week', now()) b
        left join public.shop_ledger l
          on l.user_id = v_user_id and l.game_at >= b.starts_at and l.game_at < b.ends_at),
    'season', case when v_season.code is not null then
      jsonb_build_object('code', v_season.code, 'ends_on', v_season.ends_on) end,
    'next_season', (
      select jsonb_build_object('code', d.code, 'starts_on', d.starts_on)
        from public.shop_season_days(now()) d
       where not d.is_running order by d.starts_on, d.code limit 1),
    'items', (
      select coalesce(jsonb_agg(
               jsonb_build_object(
                 'code', i.code,
                 'kind', i.kind,
                 'price', i.price,
                 'season', i.season,
                 'is_new', coalesce(i.new_until >= (now() at time zone 'Europe/Budapest')::date, false),
                 'is_sold', i.is_enabled and (i.season is null or i.season is not distinct from v_season.code),
                 'is_owned', u.item_code is not null or o.item_code is not null,
                 'is_used', coalesce(i.code in (s.celebration, s.challenge_card, s.shirt, s.hat, t.crest), false),
                 -- Only the captain changes what the team shows.
                 'can_use', i.kind <> 'emoji' and (i.kind <> 'team_crest' or v_me.is_captain))
               order by i.sort_order, i.code), '[]'::jsonb)
        from public.shop_items i
        left join public.user_items u on u.user_id = v_user_id and u.item_code = i.code
        left join public.shop_looks s on s.user_id = v_user_id
        left join public.teams t on t.id = v_me.team_id
        left join public.team_items o on o.team_id = v_me.team_id and o.item_code = i.code
       -- Something taken out of the shop, or out of season, stays with those who have it.
       where ((i.is_enabled and (i.season is null or i.season is not distinct from v_season.code))
              or u.item_code is not null or o.item_code is not null)
         and (i.kind <> 'team_crest' or v_me.team_id is not null)
         and (i.kind <> 'shirt' or public.setting_on_for('own_shirt_enabled', v_user_id))));
end;
$$;

alter table public.push_queue
  drop constraint push_queue_kind_check,
  add constraint push_queue_kind_check check (kind in (
    'message', 'friend_request', 'challenge', 'team_invitation', 'team_message', 'ticket', 'reminder',
    'new_player', 'penalty', 'more_less', 'card_battle', 'football_quiz'));

create function public.push_football_quiz()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.queue_push(new.user_id, 'football_quiz', new.id);
  return null;
end;
$$;

create trigger user_events_push_football_quiz
  after insert on public.user_events
  for each row when (new.type = 'football_quiz')
  execute function public.push_football_quiz();

revoke all on function public.push_football_quiz() from public, anon, authenticated, service_role;


create or replace function public.claim_pushes()
returns setof jsonb
language plpgsql
security definer
set search_path = ''
as $$
begin
  return query
    with claimed as (
      delete from public.push_queue q
       where q.id in (select x.id from public.push_queue x order by x.id limit 200 for update skip locked)
      returning q.*
    ), news as (
      select c.id as queue_id, c.user_id, c.kind, m.sender_id::text as id, null::text as code, null::integer as xp,
             m.sender_id as actor_id, null::text as team_name
        from claimed c join public.messages m on m.id = c.ref_id
       where c.kind = 'message' and m.read_at is null
      union all
      select c.id, c.user_id, c.kind, null, null, null, f.user_id, null
        from claimed c join public.friends f on f.user_id = c.ref_id and f.friend_id = c.user_id
       where c.kind = 'friend_request' and f.status = 'pending'
      union all
      select c.id, c.user_id, c.kind, e.payload ->> 'challenge_id', e.code, e.amount, null, null
        from claimed c join public.user_events e on e.id = c.ref_id
       where c.kind = 'challenge' and e.read_at is null
      union all
      select c.id, c.user_id, c.kind, null, null, null, i.inviter_id, t.name
        from claimed c
        cross join lateral public.open_team_invitations(c.user_id) i
        join public.teams t on t.id = i.team_id
       where c.kind = 'team_invitation' and i.id = c.ref_id and public.app_setting('teams_enabled') = 1
      union all
      select c.id, c.user_id, c.kind, null, null, null, x.user_id, t.name
        from claimed c
        join public.team_messages x on x.id = c.ref_id and x.deleted_at is null
        join public.teams t on t.id = x.team_id
        join public.team_members me on me.team_id = x.team_id and me.user_id = c.user_id
                                   and me.left_at is null and me.chat_read_seq < x.seq
       where c.kind = 'team_message'
      union all
      select c.id, c.user_id, c.kind, null, null, null, null, null
        from claimed c join public.user_events e on e.id = c.ref_id
       where c.kind = 'ticket' and e.read_at is null
      union all
      select c.id, c.user_id, c.kind, null, r.code, null, null, null
        from claimed c
        cross join lateral (select public.due_reminder(c.user_id) as code) r
       where c.kind = 'reminder' and r.code is not null
      union all
      select c.id, c.user_id, c.kind, null, null, null, (e.payload ->> 'user_id')::uuid, null
        from claimed c join public.user_events e on e.id = c.ref_id
       where c.kind = 'new_player' and e.read_at is null
      union all
      select c.id, c.user_id, c.kind, d.id::text, e.code, e.amount,
             case when d.created_by = c.user_id then d.opponent_id else d.created_by end, null
        from claimed c
        join public.user_events e on e.id = c.ref_id
        join public.penalty_duels d on d.id = (e.payload ->> 'duel_id')::uuid
       where c.kind = 'penalty' and e.read_at is null
      union all
      -- About somebody who invited; the result of a company is about nobody.
      select c.id, c.user_id, c.kind, g.id::text, e.code, e.amount,
             case when e.code in ('invited', 'invited_live') then g.created_by else (
               select min(p.user_id::text)::uuid from public.more_less_players p
                where p.game_id = g.id and p.user_id <> c.user_id having count(*) = 1) end, null
        from claimed c
        join public.user_events e on e.id = c.ref_id
        join public.more_less_games g on g.id = (e.payload ->> 'game_id')::uuid
       where c.kind = 'more_less' and e.read_at is null
      union all
      select c.id, c.user_id, c.kind, b.id::text, e.code, e.amount,
             case when b.created_by = c.user_id then b.opponent_id else b.created_by end, null
        from claimed c
        join public.user_events e on e.id = c.ref_id
        join public.card_battles b on b.id = (e.payload ->> 'battle_id')::uuid
       where c.kind = 'card_battle' and e.read_at is null
      union all
      select c.id, c.user_id, c.kind, g.id::text, e.code, e.amount,
             case when e.code = 'invited' then g.created_by else null end, null
        from claimed c
        join public.user_events e on e.id = c.ref_id
        join football_quiz.games g on g.id = (e.payload ->> 'game_id')::uuid
       where c.kind = 'football_quiz' and e.read_at is null
    )
    select jsonb_build_object(
             'kind', n.kind,
             'id', n.id,
             'code', n.code,
             'xp', n.xp,
             'nickname', p.nickname,
             'team_name', n.team_name,
             'subscriptions', s.list)
      from news n
      left join public.profiles p on p.id = n.actor_id
      cross join lateral (
        select jsonb_agg(jsonb_build_object(
                 'endpoint', s.endpoint, 'p256dh', s.p256dh, 'auth', s.auth, 'locale', s.locale)) as list
          from public.push_subscriptions s where s.user_id = n.user_id) s
     where s.list is not null and public.app_setting('push_enabled') = 1
     order by n.queue_id;
end;
$$;
