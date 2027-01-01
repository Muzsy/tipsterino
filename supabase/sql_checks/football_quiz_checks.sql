\echo 'football quiz checks starting...'
begin;

insert into auth.users (id, raw_user_meta_data)
select ('fc000000-0000-0000-0000-00000000000' || key)::uuid,
       jsonb_build_object('nickname', 'quiz_' || key, 'avatar_key', 'default',
                          'consents', '["adult","terms","privacy"]'::jsonb)
  from unnest(array['a', 'b', 'c']) key;

insert into public.staff (user_id, role)
values ('fc000000-0000-0000-0000-00000000000c', 'admin');
insert into public.testers (user_id)
values ('fc000000-0000-0000-0000-00000000000a');

do $$
declare
  v_player uuid := 'fc000000-0000-0000-0000-00000000000a';
  outsider uuid := 'fc000000-0000-0000-0000-00000000000b';
  admin uuid := 'fc000000-0000-0000-0000-00000000000c';
  first_round jsonb;
  translated jsonb;
  new_round jsonb;
  round_id uuid;
  answer jsonb;
  repeated jsonb;
  snapshot jsonb;
  question jsonb;
  correct_index integer;
  item jsonb;
  updated jsonb;
  position integer;
begin
  if has_schema_privilege('authenticated', 'football_quiz', 'USAGE')
     or has_function_privilege('anon', 'public.start_football_quiz(text)', 'EXECUTE')
     or public.app_setting('football_quiz_enabled') <> 0 then
    raise exception 'quiz must be private and disabled by default';
  end if;
  if (select count(*) from football_quiz.questions where active) < 50 then
    raise exception 'incomplete starter pack';
  end if;

  perform set_config('request.jwt.claim.sub', v_player::text, true);
  set local role authenticated;
  begin
    perform public.start_football_quiz('hu');
    raise exception 'disabled quiz started';
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.admin_import_football_quiz('[]');
    raise exception 'player imported questions';
  exception when insufficient_privilege then null;
  end;
  reset role;

  update public.app_settings set value = 2 where key = 'football_quiz_enabled';
  set local role authenticated;
  first_round := public.start_football_quiz('hu');
  translated := public.start_football_quiz('en');
  round_id := (first_round->>'id')::uuid;
  if round_id is null or translated->>'id' is distinct from round_id::text
    or jsonb_array_length(first_round->'questions') is distinct from 5
    or first_round->'questions'->0->>'prompt' = translated->'questions'->0->>'prompt' then
    raise exception 'localization or round resume failed';
  end if;
  if exists (
    select from jsonb_array_elements(first_round->'questions') q
     where q ?| array['correct','explanation','id'] or jsonb_array_length(q->'options') <> 4
  ) then raise exception 'invalid public question'; end if;
  reset role;

  perform set_config('request.jwt.claim.sub', outsider::text, true);
  set local role authenticated;
  begin
    perform public.start_football_quiz('en');
    raise exception 'tester mode let another player in';
  exception when insufficient_privilege then null;
  end;
  reset role;
  update public.app_settings set value = 1 where key = 'football_quiz_enabled';
  set local role authenticated;
  begin
    perform public.answer_football_quiz(round_id, 0, 0, 'en');
    raise exception 'player answered someone else’s round';
  exception when invalid_parameter_value then null;
  end;
  reset role;

  select questions into snapshot from football_quiz.rounds where id = round_id;
  question := snapshot->0;
  select jsonb_build_object('id', id, 'category', category, 'difficulty', difficulty,
         'source', source, 'active', active, 'translations', translations, 'correct', correct)
    into item from football_quiz.questions where id = question->>'id';
  updated := jsonb_set(item, '{translations,en,explanation}', '"Revised"');
  perform set_config('request.jwt.claim.sub', admin::text, true);
  set local role authenticated;
  begin
    perform public.admin_import_football_quiz(jsonb_build_array(updated, '{}'));
    raise exception 'invalid batch accepted';
  exception when invalid_parameter_value then null;
  end;
  reset role;
  if (select translations from football_quiz.questions where id = item->>'id')
     is distinct from item->'translations' then raise exception 'partial import'; end if;
  set local role authenticated;
  if public.admin_import_football_quiz(jsonb_build_array(updated)) <> 1 then
    raise exception 'valid batch failed';
  end if;
  reset role;
  if (select translations->'en'->>'explanation' from football_quiz.questions where id = item->>'id')
     <> 'Revised' then raise exception 'existing question was not replaced'; end if;

  perform set_config('request.jwt.claim.sub', v_player::text, true);
  set local role authenticated;
  begin
    perform public.answer_football_quiz(round_id, 1, 0, 'en');
    raise exception 'out-of-order answer accepted';
  exception when invalid_parameter_value then null;
  end;
  for position in 0..4 loop
    question := snapshot->position;
    select (slot - 1)::integer into strict correct_index
      from jsonb_array_elements_text(question->'order') with ordinality as options(idx, slot)
     where idx = question->>'correct';
    answer := public.answer_football_quiz(round_id, position, correct_index, 'en');
    if (answer->>'score')::integer is distinct from position + 1
      or (answer->>'correct')::integer is distinct from correct_index
      or answer->>'explanation' is distinct from question->'translations'->'en'->>'explanation' then
      raise exception 'incorrect scoring, shuffle or snapshot';
    end if;
    repeated := public.answer_football_quiz(round_id, position, (correct_index + 1) % 4, 'en');
    if repeated is distinct from answer then raise exception 'retry changed an answer'; end if;
  end loop;
  new_round := public.start_football_quiz('hu');
  reset role;
  if new_round->>'id' is not distinct from round_id::text
    or exists (
      select from football_quiz.rounds r
      cross join jsonb_array_elements(r.questions) q
      join football_quiz.seen s on s.player = v_player and s.question = q->>'id'
      where r.id = (new_round->>'id')::uuid
    ) then raise exception 'unseen questions were not prioritized'; end if;
end
$$;

rollback;
\echo 'football quiz checks passed'
