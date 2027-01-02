-- Return already-answered questions (with machine choice and explanation) during
-- machine games so the app can reveal each question live and keep a scoreboard,
-- without ever exposing unanswered questions. Also expose the viewer's own score
-- once they finished an open friend challenge, for the waiting screen.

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
               'score', case when p.status = 'done' and (p_game.status = 'finished' or p.user_id = p_user)
                             then p.score end,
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
  answered integer;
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

  answered := cardinality(entry.guesses);
  output := football_quiz.game_summary(game, viewer_id)
    || jsonb_build_object('answered', answered);

  if game.is_machine and answered > 0 and game.status in ('open', 'finished') then
    output := output || jsonb_build_object('turns', (
      select jsonb_agg(jsonb_build_object(
        'prompt', q.item->'translations'->p_language->'prompt',
        'explanation', q.item->'translations'->p_language->'explanation',
        'choice', entry.guesses[q.pos::integer],
        'machine_choice', game.machine_guesses[q.pos::integer],
        'correct', football_quiz.correct_slot(q.item),
        'options', (select jsonb_agg(q.item->'translations'->p_language->'options'->(o.idx::int) order by o.ordinal)
          from jsonb_array_elements_text(q.item->'order') with ordinality as o(idx, ordinal))) order by q.pos)
      from jsonb_array_elements(game.questions) with ordinality as q(item, pos)
      where q.pos <= answered));
  end if;

  if game.status = 'open' and entry.status = 'playing' then
    slot := answered;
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
