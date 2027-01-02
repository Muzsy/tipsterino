\echo 'football quiz question bank export checks starting...'
begin;

insert into auth.users (id, raw_user_meta_data)
select id, jsonb_build_object('nickname', nickname, 'avatar_key', 'default',
                              'consents', '["adult","terms","privacy"]'::jsonb)
  from (values
    ('fc200000-0000-0000-0000-000000000001'::uuid, 'quiz_export_admin'),
    ('fc200000-0000-0000-0000-000000000002'::uuid, 'quiz_export_mod'),
    ('fc200000-0000-0000-0000-000000000003'::uuid, 'quiz_export_player')
  ) as test_users(id, nickname);

insert into public.staff (user_id, role) values
  ('fc200000-0000-0000-0000-000000000001', 'admin'),
  ('fc200000-0000-0000-0000-000000000002', 'moderator');

update football_quiz.questions set active = false where id = 'world_cup-2022';

do $$
declare
  actor uuid;
  bank jsonb;
  total integer := (select count(*) from football_quiz.questions);
  sample jsonb;
begin
  if has_function_privilege('anon', 'public.admin_export_football_quiz()', 'EXECUTE') then
    raise exception 'anon can execute export';
  end if;
  foreach actor in array array['fc200000-0000-0000-0000-000000000002'::uuid,
                               'fc200000-0000-0000-0000-000000000003'::uuid] loop
    perform set_config('request.jwt.claim.sub', actor::text, true);
    set local role authenticated;
    begin
      perform public.admin_export_football_quiz();
      raise exception 'non-admin account exported the bank';
    exception when insufficient_privilege then null;
    end;
    reset role;
  end loop;

  perform set_config('request.jwt.claim.sub', 'fc200000-0000-0000-0000-000000000001', true);
  set local role authenticated;
  bank := public.admin_export_football_quiz();
  if jsonb_array_length(bank) is distinct from total then
    raise exception 'incomplete question bank';
  end if;
  select value into strict sample from jsonb_array_elements(bank)
   where value->>'id' = 'world_cup-2022';
  if sample->'active' is distinct from 'false'::jsonb
     or sample->'team_edition' is distinct from '2022'::jsonb
     or sample->'translations'->'hu'->'options'->>(sample->>'correct')::integer is distinct from 'Argentína'
     or sample->'translations'->'en'->'options'->>(sample->>'correct')::integer is distinct from 'Argentina' then
    raise exception 'inactive, localized, or edition fields are missing';
  end if;

  -- The export has no 250-item limit. Imports are still capped per batch.
  for sample in
    select jsonb_agg(value order by row_number)
      from jsonb_array_elements(bank) with ordinality as records(value, row_number)
     group by (row_number - 1) / 250
  loop
    if public.admin_import_football_quiz(sample) <> jsonb_array_length(sample) then
      raise exception 'export could not be reimported';
    end if;
  end loop;
  if public.admin_export_football_quiz() is distinct from bank then
    raise exception 'reimport changed the bank';
  end if;
  reset role;
end
$$;

rollback;
\echo 'football quiz question bank export checks passed'
