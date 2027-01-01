\echo 'football quiz distractor checks starting...'
do $$
declare
  expected record;
  question football_quiz.questions;
  option text;
  answer text;
begin
  for expected in
    select * from (values
      ('world_cup-1938', '4–2'), ('world_cup-1966', '4–2'), ('world_cup-1982', '3–1'),
      ('world_cup-1998', '3–0'), ('world_cup-2014', '1–0'),
      ('euro-1968', '2–0'), ('euro-1984', '2–0'), ('euro-2000', '2–1'), ('euro-2016', '1–0'),
      ('champions_league-1995', '1–0'), ('champions_league-1999', '2–1'),
      ('champions_league-2003', '0–0'), ('champions_league-2008', '1–1'),
      ('champions_league-2020', '1–0')
    ) as scores(id, answer)
  loop
    select * into strict question from football_quiz.questions where id = expected.id;
    answer := question.translations->'en'->'options'->>question.correct;
    if answer is distinct from expected.answer
       or question.translations->'en'->'options' is distinct from question.translations->'hu'->'options'
       or jsonb_array_length(question.translations->'en'->'options') <> 4
       or (select count(distinct value)
             from jsonb_array_elements_text(question.translations->'en'->'options')) <> 4 then
      raise exception 'incorrect result or inconsistent answer set for %', expected.id;
    end if;
    if question.translations->'en'->>'prompt' not like '%final whistle%'
       or question.translations->'hu'->>'prompt' not like '%lefújásakor%' then
      raise exception 'missing time point for %', expected.id;
    end if;
    for option in select jsonb_array_elements_text(question.translations->'en'->'options') loop
      if option !~ '^[0-9]+–[0-9]+$'
        or abs(split_part(option, '–', 1)::integer - split_part(answer, '–', 1)::integer) +
           abs(split_part(option, '–', 2)::integer - split_part(answer, '–', 2)::integer) > 2 then
        raise exception 'implausible score option for %: %', expected.id, option;
      end if;
    end loop;
  end loop;

  if not exists (
    select from football_quiz.questions q where q.id = 'euro-1968'
      and q.translations->'en'->>'prompt' like '%replay%'
      and q.translations->'hu'->>'prompt' like '%megismételt%'
  ) then raise exception 'ambiguous 1968 final'; end if;

  if exists (
    select from football_quiz.questions q
    join football_quiz.question_team_editions t on t.question = q.id
    cross join lateral jsonb_array_elements_text(q.translations->'en'->'options') opt(name)
    where strpos(lower(q.translations->'en'->>'prompt'), lower(opt.name)) > 0
  ) then raise exception 'a team is named both in a starter prompt and in its options'; end if;
end
$$;
\echo 'football quiz distractor checks passed'
