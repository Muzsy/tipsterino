insert into public.app_settings (key, value, min_value, max_value, description, tester_mode)
values
  ('football_quiz_machine_enabled', 0, 0, 2,
   'Focikvíz: gép elleni játék (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true),
  ('football_quiz_machine_per_day', 3, 0, 1000,
   'Focikvíz: ennyit játszhat egy játékos egy nap a gép ellen', false),
  ('member_football_quiz_machine_per_day', 10, 0, 1000,
   'Focikvíz: ennyit játszhat egy klubtag egy nap a gép ellen', false)
on conflict (key) do nothing;

create or replace function public.app_setting(p_key text)
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_value integer;
  v_tester_mode boolean;
begin
  select s.value, s.tester_mode into v_value, v_tester_mode
    from public.app_settings s where s.key = p_key;
  if not found then
    raise exception 'unknown app setting: %', p_key using errcode = 'no_data_found';
  end if;
  if v_tester_mode and v_value = 2 then
    return case
      when auth.uid() is not null then public.is_tester(auth.uid())::integer
      when auth.role() = 'anon' then 0
      else 1
    end;
  end if;
  if p_key in ('machine_games_per_day', 'challenges_per_day', 'penalty_machine_per_day',
               'more_less_machine_per_day', 'card_battle_machine_per_day',
               'football_quiz_machine_per_day') and public.is_member(auth.uid()) then
    return greatest(v_value, public.app_setting('member_' || p_key));
  end if;
  return v_value;
end;
$$;

alter table football_quiz.games
  drop constraint games_questions_check,
  add column is_machine boolean not null default false,
  add column machine_strength smallint check (machine_strength is null or machine_strength between 1 and 3),
  add column machine_guesses integer[] not null default '{}',
  add column machine_score integer not null default 0 check (machine_score between 0 and 15),
  add constraint games_questions_check check (
    (not is_machine and jsonb_array_length(questions) = 5)
    or (is_machine and jsonb_array_length(questions) between 5 and 15)
  ),
  add constraint games_machine_check check (
    (not is_machine and machine_strength is null and cardinality(machine_guesses) = 0 and machine_score = 0)
    or (is_machine and machine_strength between 1 and 3
        and cardinality(machine_guesses) = jsonb_array_length(questions))
  );

create index football_quiz_games_machine_day_idx
  on football_quiz.games (created_by, created_at desc) where is_machine;

alter table football_quiz.players
  drop constraint players_guesses_check,
  drop constraint players_score_check,
  add constraint players_guesses_check check (cardinality(guesses) <= 15),
  add constraint players_score_check check (score between 0 and 15);

create function football_quiz.can_play_machine(p_user uuid)
returns boolean language sql stable set search_path = '' as $$
  select football_quiz.can_play(p_user)
     and public.setting_on_for('football_quiz_machine_enabled', p_user);
$$;

create function football_quiz.machine_left(p_user uuid)
returns integer language sql stable set search_path = '' as $$
  select greatest(0, public.app_setting('football_quiz_machine_per_day') - count(*))::integer
    from football_quiz.games g
   where g.created_by = p_user and g.is_machine
     and g.created_at > now() - interval '2 days'
     and public.game_day(g.created_at) = public.game_day(now());
$$;

create function football_quiz.correct_slot(p_question jsonb)
returns integer language sql immutable set search_path = '' as $$
  select (ordinal - 1)::integer
    from jsonb_array_elements_text(p_question->'order') with ordinality as options(idx, ordinal)
   where idx = p_question->>'correct';
$$;

-- The machine decides its answer when the question is drawn, using the rolled
-- strength of the game (1..3) and the question's difficulty (1..3).
create function football_quiz.machine_pick(p_question jsonb, p_difficulty integer, p_strength smallint)
returns integer language plpgsql volatile set search_path = '' as $$
declare
  correct_index integer := football_quiz.correct_slot(p_question);
  base_chance double precision := case p_difficulty
    when 1 then 0.75
    when 3 then 0.35
    else 0.55
  end;
  strength_shift double precision := case p_strength
    when 1 then -0.12
    when 3 then 0.12
    else 0.0
  end;
  hit_chance double precision := least(0.90, greatest(0.20, base_chance + strength_shift));
begin
  if random() < hit_chance then
    return correct_index;
  end if;
  return (correct_index + 1 + floor(random() * 3)::integer) % 4;
end;
$$;

create function football_quiz.draw_machine_question(p_user uuid, p_exclude text[])
returns table(question jsonb, difficulty integer)
language sql volatile set search_path = '' as $$
  select jsonb_build_object(
           'id', q.id,
           'translations', q.translations,
           'correct', q.correct,
           'order', (select jsonb_agg(i order by random())
                       from generate_series(0, 3) i where q.id is not null)
         ) as question,
         q.difficulty
    from football_quiz.questions q
   where q.active
     and not (q.id = any(coalesce(p_exclude, '{}')))
   order by (select max(s.answered_at) from football_quiz.seen s
              where s.question = q.id and s.player = p_user) nulls first,
            random()
   limit 1;
$$;

create or replace function football_quiz.finish_challenge(p_game football_quiz.games)
returns football_quiz.games language plpgsql set search_path = '' as $$
declare
  player football_quiz.players;
  finished int;
  leaders int;
  top_score int;
  awarded_xp int;
begin
  if p_game.status <> 'open' then return p_game; end if;

  if p_game.is_machine then
    select * into strict player from football_quiz.players where game_id = p_game.id;
    if p_game.expires_at <= clock_timestamp() and player.status <> 'done' then
      update football_quiz.players set status = 'missed'
       where game_id = p_game.id and user_id = player.user_id;
      update football_quiz.games set status = 'expired',
          closed_at = least(clock_timestamp(), expires_at)
        where id = p_game.id returning * into p_game;
      return p_game;
    end if;
    if player.status <> 'done' then
      return p_game;
    end if;

    update football_quiz.games set status = 'finished',
        closed_at = least(clock_timestamp(), expires_at)
      where id = p_game.id returning * into p_game;

    awarded_xp := 0;
    if player.score > p_game.machine_score and public.app_setting('penalty_first_win_xp') > 0 then
      insert into public.xp_ledger (user_id, source, reference_id, amount)
      values (player.user_id, 'penalty', 'first_win:' || public.game_day(p_game.closed_at),
              public.app_setting('penalty_first_win_xp'))
      on conflict do nothing returning amount into awarded_xp;
      awarded_xp := coalesce(awarded_xp, 0);
      update football_quiz.players set xp = awarded_xp
       where game_id = p_game.id and user_id = player.user_id;
    end if;
    return p_game;
  end if;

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

create or replace function football_quiz.game_summary(p_game football_quiz.games, p_user uuid)
returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'id', p_game.id,
    'created_by', p_game.created_by,
    'status', p_game.status,
    'created_at', p_game.created_at,
    'expires_at', p_game.expires_at,
    'closed_at', p_game.closed_at,
    'me', p_user,
    'is_machine', p_game.is_machine,
    'total_questions', jsonb_array_length(p_game.questions),
    'sudden_death', p_game.is_machine and p_game.status = 'open' and jsonb_array_length(p_game.questions) > 5,
    'tied_score', case when p_game.is_machine and p_game.status = 'open' and jsonb_array_length(p_game.questions) > 5
      then p_game.machine_score end,
    'players', case when not p_game.is_machine then (
      select jsonb_agg(jsonb_build_object(
               'id', p.user_id, 'nickname', profile.nickname,
               'avatar_key', profile.avatar_key, 'status', p.status,
               'score', case when p_game.status = 'finished' and p.status = 'done' then p.score end,
               'xp', case when p.user_id = p_user and p_game.status = 'finished' then p.xp end)
             order by case when p_game.status = 'finished' and p.status = 'done' then p.score end desc nulls last,
                      p.user_id)
        from football_quiz.players p
        left join public.public_profiles profile on profile.id = p.user_id
       where p.game_id = p_game.id
    ) else (
      select jsonb_agg(row_json order by sort_score desc nulls last, sort_order)
        from (
          select jsonb_build_object(
                   'id', p.user_id, 'is_machine', false, 'nickname', profile.nickname,
                   'avatar_key', profile.avatar_key, 'status', p.status,
                   'score', case when p_game.status = 'finished' and p.status = 'done' then p.score end,
                   'xp', case when p.user_id = p_user and p_game.status = 'finished' then p.xp end
                 ) as row_json,
                 case when p_game.status = 'finished' and p.status = 'done' then p.score end as sort_score,
                 0 as sort_order
            from football_quiz.players p
            left join public.public_profiles profile on profile.id = p.user_id
           where p.game_id = p_game.id
          union all
          select jsonb_build_object(
                   'id', null, 'is_machine', true, 'nickname', '',
                   'avatar_key', null,
                   'status', case when p_game.status = 'finished' then 'done' else 'playing' end,
                   'score', case when p_game.status = 'finished' then p_game.machine_score end,
                   'xp', null
                 ) as row_json,
                 case when p_game.status = 'finished' then p_game.machine_score end as sort_score,
                 1 as sort_order
        ) sides
    ) end
  );
$$;

create or replace function public.get_football_quiz_challenge_options()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare player uuid := football_quiz.challenge_player();
begin
  return jsonb_build_object(
    'hours', public.app_setting('football_quiz_answer_hours'),
    'machine_left', case when football_quiz.can_play_machine(player)
      then football_quiz.machine_left(player) else null end,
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

create function public.start_football_quiz_machine(p_request_id uuid)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  viewer_id uuid := football_quiz.challenge_player();
  game football_quiz.games;
  strength smallint;
  pack jsonb := '[]'::jsonb;
  picks integer[] := '{}';
  row_q record;
begin
  if not football_quiz.can_play_machine(viewer_id) then
    raise exception 'quiz_disabled' using errcode = '42501';
  end if;
  if p_request_id is null then
    return jsonb_build_object('reason', 'invalid_request');
  end if;

  perform pg_advisory_xact_lock(hashtext('football_quiz_challenge'), hashtext(viewer_id::text));
  select * into game from football_quiz.games where created_by = viewer_id and request_id = p_request_id;
  if found then return jsonb_build_object('id', game.id); end if;

  if football_quiz.machine_left(viewer_id) = 0 then
    return jsonb_build_object(
      'reason', 'too_many_games',
      'limit', public.app_setting('football_quiz_machine_per_day')
    );
  end if;

  strength := 1 + floor(random() * 3)::smallint;

  for row_q in
    select jsonb_build_object(
             'id', q.id,
             'translations', q.translations,
             'correct', q.correct,
             'order', (select jsonb_agg(i order by random())
                         from generate_series(0, 3) i where q.id is not null)
           ) as item,
           q.difficulty
      from (
        select q.* from football_quiz.questions q where q.active
         order by (select max(s.answered_at) from football_quiz.seen s
                    where s.question = q.id and s.player = viewer_id) nulls first,
                  random()
         limit 5
      ) q
     order by random()
  loop
    pack := pack || jsonb_build_array(row_q.item);
    picks := array_append(picks, football_quiz.machine_pick(row_q.item, row_q.difficulty, strength));
  end loop;

  if jsonb_array_length(pack) < 5 then
    return jsonb_build_object('reason', 'no_data');
  end if;

  insert into football_quiz.games (
    created_by, request_id, expires_at, questions,
    is_machine, machine_strength, machine_guesses, machine_score
  )
  values (
    viewer_id, p_request_id,
    now() + make_interval(hours => public.app_setting('football_quiz_answer_hours')),
    pack, true, strength, picks, 0
  )
  returning * into game;

  insert into football_quiz.players (game_id, user_id, status)
  values (game.id, viewer_id, 'playing');

  return jsonb_build_object('id', game.id);
end;
$$;

create or replace function public.play_football_quiz_challenge(
  p_game uuid, p_language text, p_action text default 'read', p_position int default null, p_choice int default null
)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  viewer_id uuid := football_quiz.challenge_player();
  game football_quiz.games;
  entry football_quiz.players;
  slot integer;
  total integer;
  question jsonb;
  correct_index integer;
  machine_hit integer;
  used_ids text[];
  extra record;
  next_pick integer;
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
      total := jsonb_array_length(game.questions);
      -- A retried or competing answer cannot change the originally stored choice.
      if p_position is not distinct from slot and p_choice between 0 and 3 and slot < total then
        question := game.questions->slot;
        correct_index := football_quiz.correct_slot(question);

        if not game.is_machine then
          update football_quiz.players set guesses = array_append(guesses, p_choice),
            score = score + (p_choice = correct_index)::integer,
            status = case when slot = 4 then 'done' else 'playing' end
           where game_id = p_game and user_id = viewer_id returning * into entry;
        else
          machine_hit := (game.machine_guesses[slot + 1] = correct_index)::integer;
          update football_quiz.games set machine_score = machine_score + machine_hit
           where id = p_game returning * into game;
          update football_quiz.players set guesses = array_append(guesses, p_choice),
            score = score + (p_choice = correct_index)::integer
           where game_id = p_game and user_id = viewer_id returning * into entry;

          if slot + 1 = total then
            if entry.score <> game.machine_score or total >= 15 then
              update football_quiz.players set status = 'done'
               where game_id = p_game and user_id = viewer_id returning * into entry;
            else
              -- Tied after the 5th (or sudden-death) question: draw one extra question.
              select array_agg(q.item->>'id') into used_ids
                from jsonb_array_elements(game.questions) as q(item);
              select d.question, d.difficulty into extra
                from football_quiz.draw_machine_question(viewer_id, used_ids) d;
              if extra.question is null then
                update football_quiz.players set status = 'done'
                 where game_id = p_game and user_id = viewer_id returning * into entry;
              else
                next_pick := football_quiz.machine_pick(extra.question, extra.difficulty, game.machine_strength);
                update football_quiz.games
                   set questions = questions || jsonb_build_array(extra.question),
                       machine_guesses = array_append(machine_guesses, next_pick)
                 where id = p_game returning * into game;
              end if;
            end if;
          end if;
        end if;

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
      select jsonb_agg(jsonb_build_object(
        'prompt', q.item->'translations'->p_language->'prompt',
        'explanation', q.item->'translations'->p_language->'explanation',
        'choice', entry.guesses[q.pos::integer],
        'machine_choice', case when game.is_machine then game.machine_guesses[q.pos::integer] end,
        'correct', football_quiz.correct_slot(q.item),
        'options', (select jsonb_agg(q.item->'translations'->p_language->'options'->(o.idx::int) order by o.ordinal)
          from jsonb_array_elements_text(q.item->'order') with ordinality as o(idx, ordinal))) order by q.pos)
      from jsonb_array_elements(game.questions) with ordinality as q(item, pos)));
  end if;
  return output;
end;
$$;

revoke all on function
  football_quiz.can_play_machine(uuid),
  football_quiz.machine_left(uuid),
  football_quiz.correct_slot(jsonb),
  football_quiz.machine_pick(jsonb, integer, smallint),
  football_quiz.draw_machine_question(uuid, text[]),
  public.start_football_quiz_machine(uuid)
  from public, anon, authenticated, service_role;

grant execute on function public.start_football_quiz_machine(uuid) to authenticated;
