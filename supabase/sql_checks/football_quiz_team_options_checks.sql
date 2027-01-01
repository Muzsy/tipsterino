\echo 'football quiz team options checks starting...'
begin;

insert into auth.users (id, raw_user_meta_data)
values ('fc100000-0000-0000-0000-000000000001',
        '{"nickname":"quiz_team_editor","avatar_key":"default","consents":["adult","terms","privacy"]}');
insert into public.staff (user_id, role)
values ('fc100000-0000-0000-0000-000000000001', 'admin');

do $$
declare
  item jsonb;
  bad jsonb;
  another jsonb;
  detail text;
begin
  if (select count(*) from football_quiz.question_team_editions) < 44 then
    raise exception 'missing verified starter questions';
  end if;
  select jsonb_build_object('id', id, 'category', category, 'difficulty', difficulty,
         'source', source, 'active', active, 'translations', translations, 'correct', correct)
    into strict item from football_quiz.questions where id = 'world_cup-2022';
  if item->'translations'->'hu'->'options' <>
    '["Argentína","Franciaország","Horvátország","Marokkó"]'::jsonb then
    raise exception '2022 options must be the four semifinalists';
  end if;
  if item->'translations'->'hu'->'options'->>(item->>'correct')::integer <> 'Argentína' then
    raise exception 'replacement changed the winning answer';
  end if;
  if exists (
    select from football_quiz.question_team_editions e
    join football_quiz.questions q on q.id = e.question
    join football_quiz.team_editions roster on roster.category = e.category and roster.edition = e.edition
    where not (q.translations->'en'->'options' <@ roster.en
           and q.translations->'hu'->'options' <@ roster.hu)
  ) then raise exception 'a linked question contains an invalid team'; end if;

  perform set_config('request.jwt.claim.sub', 'fc100000-0000-0000-0000-000000000001', true);
  set local role authenticated;

  bad := jsonb_set(item, '{translations,hu,options,3}', '"Szovjetunió"');
  begin
    perform public.admin_import_football_quiz(jsonb_build_array(bad));
    raise exception 'a revision bypassed validation by omitting the edition';
  exception when invalid_parameter_value then
    get stacked diagnostics detail = pg_exception_detail;
    if detail <> '1' then raise exception 'the invalid row was not identified'; end if;
  end;

  another := item || '{"id":"check-2022-team","team_edition":2022}';
  bad := jsonb_set(another, '{translations,hu,options}', '["Franciaország","Argentína","Horvátország","Marokkó"]');
  begin
    perform public.admin_import_football_quiz(jsonb_build_array(another, bad || '{"id":"check-2022-bad"}'));
    raise exception 'different teams at the same answer index were accepted';
  exception when invalid_parameter_value then
    get stacked diagnostics detail = pg_exception_detail;
    if detail <> '2' then raise exception 'the invalid row was not identified'; end if;
  end;

  reset role;
  if exists (select from football_quiz.questions where id in ('check-2022-team', 'check-2022-bad')) then
    raise exception 'invalid batch was partially saved';
  end if;
  set local role authenticated;
  if public.admin_import_football_quiz(jsonb_build_array(another)) <> 1 then
    raise exception 'valid edition was rejected';
  end if;
  reset role;
  if not exists (select from football_quiz.question_team_editions where question = 'check-2022-team' and edition = 2022) then
    raise exception 'edition was not stored for future revisions';
  end if;
end
$$;

rollback;
\echo 'football quiz team options checks passed'
