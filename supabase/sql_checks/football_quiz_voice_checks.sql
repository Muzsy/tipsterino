\echo 'football quiz voice checks starting...'
do $$
begin
  if (select count(*) from football_quiz.questions
       where id ~ '^(world_cup|euro|champions_league)-[0-9]{4}$'
         and length(translations->'en'->>'prompt') between 20 and 150
         and length(translations->'hu'->>'prompt') between 20 and 150
         and strpos(translations->'en'->>'prompt', right(id, 4)) > 0
         and strpos(translations->'hu'->>'prompt', right(id, 4)) > 0) < 58 then
    raise exception 'missing or overly long bilingual starter prompt';
  end if;

  if not exists (
    select from football_quiz.questions where id = 'world_cup-2022'
      and translations->'hu'->>'prompt' = 'Na, ki emelte magasba a kupát a 2022-es férfi-vb-n?'
      and translations->'en'->>'prompt' = 'Go on, who lifted the trophy at the 2022 men’s World Cup?'
      and translations->'hu'->'options'->>correct = 'Argentína'
      and translations->'en'->'options'->>correct = 'Argentina'
  ) then raise exception 'winner prompt revision or original answer missing'; end if;

  if not exists (
    select from football_quiz.questions where id = 'champions_league-2019'
      and translations->'hu'->>'prompt' like '%második a 2019-es BL-ben?'
      and translations->'en'->>'prompt' like '%finished second in the 2019 Champions League?'
      and translations->'en'->'options'->>correct = 'Tottenham'
  ) then raise exception 'runner-up prompt revision or original answer missing'; end if;

  if not exists (
    select from football_quiz.questions where id = 'euro-1968'
      and translations->'hu'->>'prompt' like '%megismételt 1968-as Olaszország–Jugoszlávia%lefújásakor?'
      and translations->'en'->>'prompt' like '%final whistle of Italy vs Yugoslavia%final replay?'
      and translations->'en'->'options'->>correct = '2–0'
  ) then raise exception 'score prompt revision or original answer missing'; end if;
end
$$;
\echo 'football quiz voice checks passed'
