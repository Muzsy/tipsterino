insert into public.app_settings (key, value, min_value, max_value, description, tester_mode)
values ('football_quiz_enabled', 0, 0, 2,
        'Focikvíz (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);

create schema football_quiz;
revoke all on schema football_quiz from public, anon, authenticated;

create table football_quiz.questions (
  id text primary key,
  category text not null,
  difficulty integer not null check (difficulty between 1 and 3),
  source text not null,
  active boolean not null,
  translations jsonb not null,
  correct integer not null check (correct between 0 and 3)
);

create table football_quiz.rounds (
  id uuid primary key default gen_random_uuid(),
  player uuid not null references public.profiles(id) on delete cascade,
  questions jsonb not null,
  guesses integer[] not null default '{}',
  score integer not null default 0
);
create unique index football_quiz_one_open_round on football_quiz.rounds (player)
  where cardinality(guesses) < 5;
create index football_quiz_rounds_player on football_quiz.rounds (player);

create table football_quiz.seen (
  player uuid not null references public.profiles(id) on delete cascade,
  question text not null references football_quiz.questions(id),
  answered_at timestamptz not null,
  primary key (player, question)
);

alter table football_quiz.questions enable row level security;
alter table football_quiz.rounds enable row level security;
alter table football_quiz.seen enable row level security;

-- A replacement preserves the stable question id and takes effect in new rounds.
-- One malformed item rejects the entire batch.
create function football_quiz.import_questions(p_questions jsonb)
returns integer
language plpgsql
set search_path = ''
as $$
declare
  item jsonb;
  translation jsonb;
  lang text;
  ids text[] := '{}';
begin
  if jsonb_typeof(p_questions) is distinct from 'array' then
    raise exception 'quiz_invalid_batch' using errcode = '22023';
  end if;
  if jsonb_array_length(p_questions) not between 1 and 250 then
    raise exception 'quiz_invalid_batch' using errcode = '22023';
  end if;

  for item in select value from jsonb_array_elements(p_questions) loop
    if coalesce(item->>'id', '') !~ '^[a-z0-9][a-z0-9_-]{0,79}$'
      or item->>'id' = any(ids)
      or coalesce(item->>'category', '') !~ '^[a-z0-9][a-z0-9_-]{0,39}$'
      or jsonb_typeof(item->'difficulty') is distinct from 'number'
      or coalesce(item->>'difficulty', '') !~ '^[1-3]$'
      or jsonb_typeof(item->'correct') is distinct from 'number'
      or coalesce(item->>'correct', '') !~ '^[0-3]$'
      or jsonb_typeof(item->'active') is distinct from 'boolean'
      or coalesce(item->>'source', '') !~ '^https://[^[:space:]]+$'
      or char_length(item->>'source') > 500 then
      raise exception 'quiz_invalid_question' using errcode = '22023',
        detail = (cardinality(ids) + 1)::text;
    end if;
    foreach lang in array array['hu', 'en'] loop
      translation := item->'translations'->lang;
      if jsonb_typeof(translation->'prompt') is distinct from 'string'
        or char_length(btrim(translation->>'prompt')) not between 1 and 240
        or jsonb_typeof(translation->'explanation') is distinct from 'string'
        or char_length(btrim(translation->>'explanation')) not between 1 and 400
        or jsonb_typeof(translation->'options') is distinct from 'array' then
        raise exception 'quiz_invalid_question' using errcode = '22023',
          detail = (cardinality(ids) + 1)::text;
      end if;
      if jsonb_array_length(translation->'options') <> 4 or (
        select count(distinct lower(btrim(value #>> '{}')))
          from jsonb_array_elements(translation->'options')
         where jsonb_typeof(value) = 'string'
           and char_length(btrim(value #>> '{}')) between 1 and 100
      ) <> 4 then
        raise exception 'quiz_invalid_question' using errcode = '22023',
          detail = (cardinality(ids) + 1)::text;
      end if;
    end loop;
    ids := array_append(ids, item->>'id');
  end loop;

  insert into football_quiz.questions (id, category, difficulty, source, active, translations, correct)
  select value->>'id', value->>'category', (value->>'difficulty')::integer,
         value->>'source', (value->>'active')::boolean, value->'translations', (value->>'correct')::integer
    from jsonb_array_elements(p_questions)
   order by value->>'id'
  on conflict (id) do update set category = excluded.category, difficulty = excluded.difficulty,
    source = excluded.source, active = excluded.active, translations = excluded.translations,
    correct = excluded.correct;
  return cardinality(ids);
end;
$$;

create function public.admin_import_football_quiz(p_questions jsonb)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.require_staff(true);
  return football_quiz.import_questions(p_questions);
end;
$$;

create function football_quiz.require_player(p_language text)
returns uuid
language plpgsql
set search_path = ''
as $$
declare
  player_id uuid := auth.uid();
begin
  if player_id is null or public.is_suspended(player_id)
     or public.app_setting('football_quiz_enabled') <> 1 then
    raise exception 'quiz_disabled' using errcode = '42501';
  end if;
  if p_language is null or p_language not in ('en', 'hu') then
    raise exception 'quiz_invalid_language' using errcode = '22023';
  end if;
  return player_id;
end;
$$;

create function public.start_football_quiz(p_language text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  player_id uuid := football_quiz.require_player(p_language);
  current_round football_quiz.rounds;
  pack jsonb;
  prompts jsonb;
begin
  -- Synchronize starts, including simultaneous clicks in different tabs.
  perform pg_advisory_xact_lock(hashtextextended('football_quiz:' || player_id::text, 0));
  select * into current_round from football_quiz.rounds
   where player = player_id and cardinality(guesses) < 5;
  if not found then
    select jsonb_agg(jsonb_build_object(
      'id', id, 'translations', translations, 'correct', correct, 'order', option_order
    ) order by random()) into pack
    from (
      select q.*, (select jsonb_agg(i order by random()) from generate_series(0, 3) i
                    where q.id is not null) as option_order
        from football_quiz.questions q
        left join football_quiz.seen s on s.player = player_id and s.question = q.id
       where q.active
       order by s.answered_at nulls first, random()
       limit 5
    ) picked;
    if pack is null or jsonb_array_length(pack) < 5 then return null; end if;
    insert into football_quiz.rounds (player, questions) values (player_id, pack)
      returning * into current_round;
  end if;

  select jsonb_agg(jsonb_build_object(
    'prompt', item->'translations'->p_language->'prompt',
    'options', (
      select jsonb_agg(item->'translations'->p_language->'options'->(idx::integer) order by position)
        from jsonb_array_elements_text(item->'order') with ordinality as options(idx, position)
    )
  ) order by slot) into prompts
  from jsonb_array_elements(current_round.questions) with ordinality as pack(item, slot);
  return jsonb_build_object('id', current_round.id, 'questions', prompts,
    'answered', cardinality(current_round.guesses), 'score', current_round.score);
end;
$$;

create function public.answer_football_quiz(
  p_round uuid, p_position integer, p_choice integer, p_language text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  player_id uuid := football_quiz.require_player(p_language);
  current_round football_quiz.rounds;
  selected_question jsonb;
  correct_index integer;
  chosen_index integer;
begin
  if p_position is null or p_position not between 0 and 4
    or p_choice is null or p_choice not between 0 and 3 then
    raise exception 'quiz_invalid_answer' using errcode = '22023';
  end if;
  select * into current_round from football_quiz.rounds
   where id = p_round and player = player_id for update;
  if not found or p_position > cardinality(current_round.guesses) then
    raise exception 'quiz_invalid_round' using errcode = '22023';
  end if;
  selected_question := current_round.questions->p_position;
  select (slot - 1)::integer into strict correct_index
    from jsonb_array_elements_text(selected_question->'order') with ordinality as options(idx, slot)
   where idx = selected_question->>'correct';

  if p_position = cardinality(current_round.guesses) then
    chosen_index := p_choice;
    update football_quiz.rounds
       set guesses = array_append(guesses, chosen_index),
           score = score + (correct_index = chosen_index)::integer
     where id = p_round returning * into current_round;
    insert into football_quiz.seen (player, question, answered_at)
      values (player_id, selected_question->>'id', now())
      on conflict (player, question) do update set answered_at = excluded.answered_at;
  else
    chosen_index := current_round.guesses[p_position + 1];
  end if;

  return jsonb_build_object('choice', chosen_index, 'correct', correct_index,
    'explanation', selected_question->'translations'->p_language->'explanation', 'score', current_round.score);
end;
$$;

revoke all on function public.start_football_quiz(text),
  public.answer_football_quiz(uuid, integer, integer, text),
  public.admin_import_football_quiz(jsonb) from public, anon, authenticated, service_role;
grant execute on function public.start_football_quiz(text),
  public.answer_football_quiz(uuid, integer, integer, text),
  public.admin_import_football_quiz(jsonb) to authenticated;

-- Starter pack. Each item cites the competition organizer.
select football_quiz.import_questions($questions$
[
  {"id":"world_cup-1930","category":"world_cup","difficulty":2,"source":"https://www.fifa.com/en/articles/world-cup-champions-1930-1978-uruguay-italy-germany-brazil-england-argentina","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 1930 men’s World Cup?","options":["Uruguay","Netherlands","Sweden","Greece"],"explanation":"Uruguay beat Argentina (4–2)."},"hu":{"prompt":"Ki nyerte az 1930-as férfi-vb döntőjét?","options":["Uruguay","Hollandia","Svédország","Görögország"],"explanation":"A győztes Uruguay, a vesztes Argentína volt. A döntő eredménye 4–2."}}},
  {"id":"world_cup-1934","category":"world_cup","difficulty":2,"source":"https://www.fifa.com/en/articles/world-cup-champions-1930-1978-uruguay-italy-germany-brazil-england-argentina","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to Italy in the 1934 men’s World Cup final?","options":["Czechoslovakia","England","Soviet Union","Sweden"],"explanation":"Italy beat Czechoslovakia after extra time (2–1)."},"hu":{"prompt":"Melyik csapat végzett a második helyen az 1934-es férfi-vb döntője után?","options":["Csehszlovákia","Anglia","Szovjetunió","Svédország"],"explanation":"A győztes Olaszország, a vesztes Csehszlovákia volt. Az eredmény hosszabbítás után 2–1."}}},
  {"id":"world_cup-1938","category":"world_cup","difficulty":2,"source":"https://www.fifa.com/en/articles/world-cup-champions-1930-1978-uruguay-italy-germany-brazil-england-argentina","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the 1938 men’s World Cup final, before any penalty shootout?","options":["4–2","3–1","2–1","0–0"],"explanation":"Italy beat Hungary (4–2)."},"hu":{"prompt":"Mi volt az 1938-as férfi-vb-döntő eredménye az esetleges tizenegyespárbaj előtt?","options":["4–2","3–1","2–1","0–0"],"explanation":"A győztes Olaszország, a vesztes Magyarország volt. A döntő eredménye 4–2."}}},
  {"id":"world_cup-1954","category":"world_cup","difficulty":2,"source":"https://www.fifa.com/en/articles/world-cup-champions-1930-1978-uruguay-italy-germany-brazil-england-argentina","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing Hungary in the 1954 men’s World Cup final?","options":["West Germany","Czechia","Spain","Croatia"],"explanation":"West Germany beat Hungary (3–2)."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát az 1954-es férfi-vb döntője után?","options":["NSZK","Csehország","Spanyolország","Horvátország"],"explanation":"A győztes NSZK, a vesztes Magyarország volt. A döntő eredménye 3–2."}}},
  {"id":"world_cup-1958","category":"world_cup","difficulty":2,"source":"https://www.fifa.com/en/articles/world-cup-champions-1930-1978-uruguay-italy-germany-brazil-england-argentina","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 1958 men’s World Cup?","options":["Brazil","Belgium","Argentina","Hungary"],"explanation":"Brazil beat Sweden (5–2)."},"hu":{"prompt":"Ki nyerte az 1958-as férfi-vb döntőjét?","options":["Brazília","Belgium","Argentína","Magyarország"],"explanation":"A győztes Brazília, a vesztes Svédország volt. A döntő eredménye 5–2."}}},
  {"id":"world_cup-1962","category":"world_cup","difficulty":2,"source":"https://www.fifa.com/en/articles/world-cup-champions-1930-1978-uruguay-italy-germany-brazil-england-argentina","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to Brazil in the 1962 men’s World Cup final?","options":["Czechoslovakia","Croatia","Yugoslavia","Italy"],"explanation":"Brazil beat Czechoslovakia (3–1)."},"hu":{"prompt":"Melyik csapat végzett a második helyen az 1962-es férfi-vb döntője után?","options":["Csehszlovákia","Horvátország","Jugoszlávia","Olaszország"],"explanation":"A győztes Brazília, a vesztes Csehszlovákia volt. A döntő eredménye 3–1."}}},
  {"id":"world_cup-1966","category":"world_cup","difficulty":2,"source":"https://www.fifa.com/en/articles/world-cup-champions-1930-1978-uruguay-italy-germany-brazil-england-argentina","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the 1966 men’s World Cup final, before any penalty shootout?","options":["4–2","1–0","2–1","3–2"],"explanation":"England beat West Germany after extra time (4–2)."},"hu":{"prompt":"Mi volt az 1966-os férfi-vb-döntő eredménye az esetleges tizenegyespárbaj előtt?","options":["4–2","1–0","2–1","3–2"],"explanation":"A győztes Anglia, a vesztes NSZK volt. Az eredmény hosszabbítás után 4–2."}}},
  {"id":"world_cup-1970","category":"world_cup","difficulty":2,"source":"https://www.fifa.com/en/articles/world-cup-champions-1930-1978-uruguay-italy-germany-brazil-england-argentina","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing Italy in the 1970 men’s World Cup final?","options":["Brazil","Yugoslavia","Portugal","Uruguay"],"explanation":"Brazil beat Italy (4–1)."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát az 1970-es férfi-vb döntője után?","options":["Brazília","Jugoszlávia","Portugália","Uruguay"],"explanation":"A győztes Brazília, a vesztes Olaszország volt. A döntő eredménye 4–1."}}},
  {"id":"world_cup-1974","category":"world_cup","difficulty":2,"source":"https://www.fifa.com/en/articles/world-cup-champions-1930-1978-uruguay-italy-germany-brazil-england-argentina","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 1974 men’s World Cup?","options":["West Germany","Brazil","Yugoslavia","Portugal"],"explanation":"West Germany beat Netherlands (2–1)."},"hu":{"prompt":"Ki nyerte az 1974-es férfi-vb döntőjét?","options":["NSZK","Brazília","Jugoszlávia","Portugália"],"explanation":"A győztes NSZK, a vesztes Hollandia volt. A döntő eredménye 2–1."}}},
  {"id":"world_cup-1978","category":"world_cup","difficulty":2,"source":"https://www.fifa.com/en/articles/world-cup-champions-1930-1978-uruguay-italy-germany-brazil-england-argentina","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to Argentina in the 1978 men’s World Cup final?","options":["Netherlands","Portugal","West Germany","Denmark"],"explanation":"Argentina beat Netherlands after extra time (3–1)."},"hu":{"prompt":"Melyik csapat végzett a második helyen az 1978-as férfi-vb döntője után?","options":["Hollandia","Portugália","NSZK","Dánia"],"explanation":"A győztes Argentína, a vesztes Hollandia volt. Az eredmény hosszabbítás után 3–1."}}},
  {"id":"world_cup-1982","category":"world_cup","difficulty":2,"source":"https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the 1982 men’s World Cup final, before any penalty shootout?","options":["3–1","3–3","3–2","2–1"],"explanation":"Italy beat West Germany (3–1)."},"hu":{"prompt":"Mi volt az 1982-es férfi-vb-döntő eredménye az esetleges tizenegyespárbaj előtt?","options":["3–1","3–3","3–2","2–1"],"explanation":"A győztes Olaszország, a vesztes NSZK volt. A döntő eredménye 3–1."}}},
  {"id":"world_cup-1986","category":"world_cup","difficulty":1,"source":"https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing West Germany in the 1986 men’s World Cup final?","options":["Argentina","Soviet Union","Netherlands","Sweden"],"explanation":"Argentina beat West Germany (3–2)."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát az 1986-os férfi-vb döntője után?","options":["Argentína","Szovjetunió","Hollandia","Svédország"],"explanation":"A győztes Argentína, a vesztes NSZK volt. A döntő eredménye 3–2."}}},
  {"id":"world_cup-1990","category":"world_cup","difficulty":1,"source":"https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 1990 men’s World Cup?","options":["West Germany","Spain","Hungary","Czechoslovakia"],"explanation":"West Germany beat Argentina (1–0)."},"hu":{"prompt":"Ki nyerte az 1990-es férfi-vb döntőjét?","options":["NSZK","Spanyolország","Magyarország","Csehszlovákia"],"explanation":"A győztes NSZK, a vesztes Argentína volt. A döntő eredménye 1–0."}}},
  {"id":"world_cup-1994","category":"world_cup","difficulty":1,"source":"https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to Brazil in the 1994 men’s World Cup final?","options":["Italy","Uruguay","Argentina","England"],"explanation":"Brazil beat Italy on penalties after a 0–0 draw."},"hu":{"prompt":"Melyik csapat végzett a második helyen az 1994-es férfi-vb döntője után?","options":["Olaszország","Uruguay","Argentína","Anglia"],"explanation":"Brazília tizenegyesekkel nyert. A párbaj előtt 0–0 volt az állás, az ellenfél Olaszország."}}},
  {"id":"world_cup-1998","category":"world_cup","difficulty":2,"source":"https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the 1998 men’s World Cup final, before any penalty shootout?","options":["3–0","3–2","2–0","2–1"],"explanation":"France beat Brazil (3–0)."},"hu":{"prompt":"Mi volt az 1998-as férfi-vb-döntő eredménye az esetleges tizenegyespárbaj előtt?","options":["3–0","3–2","2–0","2–1"],"explanation":"A győztes Franciaország, a vesztes Brazília volt. A döntő eredménye 3–0."}}},
  {"id":"world_cup-2002","category":"world_cup","difficulty":1,"source":"https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing Germany in the 2002 men’s World Cup final?","options":["Brazil","Netherlands","Spain","France"],"explanation":"Brazil beat Germany (2–0)."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát a 2002-es férfi-vb döntője után?","options":["Brazília","Hollandia","Spanyolország","Franciaország"],"explanation":"A győztes Brazília, a vesztes Németország volt. A döntő eredménye 2–0."}}},
  {"id":"world_cup-2006","category":"world_cup","difficulty":1,"source":"https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 2006 men’s World Cup?","options":["Italy","Soviet Union","Greece","Spain"],"explanation":"Italy beat France on penalties after a 1–1 draw."},"hu":{"prompt":"Ki nyerte a 2006-os férfi-vb döntőjét?","options":["Olaszország","Szovjetunió","Görögország","Spanyolország"],"explanation":"Olaszország tizenegyesekkel nyert. A párbaj előtt 1–1 volt az állás, az ellenfél Franciaország."}}},
  {"id":"world_cup-2010","category":"world_cup","difficulty":1,"source":"https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to Spain in the 2010 men’s World Cup final?","options":["Netherlands","Sweden","Hungary","Croatia"],"explanation":"Spain beat Netherlands after extra time (1–0)."},"hu":{"prompt":"Melyik csapat végzett a második helyen a 2010-es férfi-vb döntője után?","options":["Hollandia","Svédország","Magyarország","Horvátország"],"explanation":"A győztes Spanyolország, a vesztes Hollandia volt. Az eredmény hosszabbítás után 1–0."}}},
  {"id":"world_cup-2014","category":"world_cup","difficulty":2,"source":"https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the 2014 men’s World Cup final, before any penalty shootout?","options":["1–0","0–0","2–1","3–3"],"explanation":"Germany beat Argentina after extra time (1–0)."},"hu":{"prompt":"Mi volt a 2014-es férfi-vb-döntő eredménye az esetleges tizenegyespárbaj előtt?","options":["1–0","0–0","2–1","3–3"],"explanation":"A győztes Németország, a vesztes Argentína volt. Az eredmény hosszabbítás után 1–0."}}},
  {"id":"world_cup-2018","category":"world_cup","difficulty":1,"source":"https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing Croatia in the 2018 men’s World Cup final?","options":["France","Greece","Argentina","Belgium"],"explanation":"France beat Croatia (4–2)."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát a 2018-as férfi-vb döntője után?","options":["Franciaország","Görögország","Argentína","Belgium"],"explanation":"A győztes Franciaország, a vesztes Horvátország volt. A döntő eredménye 4–2."}}},
  {"id":"world_cup-2022","category":"world_cup","difficulty":1,"source":"https://www.fifa.com/en/tournaments/mens/worldcup/articles/world-cup-champions-1982-2026-italy-argentina-germany-brazil-france-spain","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 2022 men’s World Cup?","options":["Argentina","Spain","Uruguay","Netherlands"],"explanation":"Argentina beat France on penalties after a 3–3 draw."},"hu":{"prompt":"Ki nyerte a 2022-es férfi-vb döntőjét?","options":["Argentína","Spanyolország","Uruguay","Hollandia"],"explanation":"Argentína tizenegyesekkel nyert. A párbaj előtt 3–3 volt az állás, az ellenfél Franciaország."}}},
  {"id":"euro-1960","category":"euro","difficulty":2,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 1960 men’s EURO?","options":["Soviet Union","Belgium","Argentina","Croatia"],"explanation":"Soviet Union beat Yugoslavia after extra time (2–1)."},"hu":{"prompt":"Ki nyerte az 1960-as férfi-Eb döntőjét?","options":["Szovjetunió","Belgium","Argentína","Horvátország"],"explanation":"A győztes Szovjetunió, a vesztes Jugoszlávia volt. Az eredmény hosszabbítás után 2–1."}}},
  {"id":"euro-1964","category":"euro","difficulty":2,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to Spain in the 1964 men’s EURO final?","options":["Soviet Union","West Germany","Argentina","Belgium"],"explanation":"Spain beat Soviet Union (2–1)."},"hu":{"prompt":"Melyik csapat végzett a második helyen az 1964-es férfi-Eb döntője után?","options":["Szovjetunió","NSZK","Argentína","Belgium"],"explanation":"A győztes Spanyolország, a vesztes Szovjetunió volt. A döntő eredménye 2–1."}}},
  {"id":"euro-1968","category":"euro","difficulty":2,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the replay of the 1968 men’s EURO final?","options":["2–0","3–2","3–1","4–2"],"explanation":"Italy beat Yugoslavia in a replay (2–0)."},"hu":{"prompt":"Mi lett az 1968-as férfi-Eb megismételt döntőjének eredménye?","options":["2–0","3–2","3–1","4–2"],"explanation":"A győztes Olaszország, a vesztes Jugoszlávia volt. Az eredmény a megismételt döntőben 2–0."}}},
  {"id":"euro-1972","category":"euro","difficulty":2,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing Soviet Union in the 1972 men’s EURO final?","options":["West Germany","Germany","Czechia","Croatia"],"explanation":"West Germany beat Soviet Union (3–0)."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát az 1972-es férfi-Eb döntője után?","options":["NSZK","Németország","Csehország","Horvátország"],"explanation":"A győztes NSZK, a vesztes Szovjetunió volt. A döntő eredménye 3–0."}}},
  {"id":"euro-1976","category":"euro","difficulty":2,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 1976 men’s EURO?","options":["Czechoslovakia","Uruguay","Hungary","France"],"explanation":"Czechoslovakia beat West Germany on penalties after a 2–2 draw."},"hu":{"prompt":"Ki nyerte az 1976-os férfi-Eb döntőjét?","options":["Csehszlovákia","Uruguay","Magyarország","Franciaország"],"explanation":"Csehszlovákia tizenegyesekkel nyert. A párbaj előtt 2–2 volt az állás, az ellenfél NSZK."}}},
  {"id":"euro-1980","category":"euro","difficulty":1,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to West Germany in the 1980 men’s EURO final?","options":["Belgium","Sweden","Croatia","Germany"],"explanation":"West Germany beat Belgium (2–1)."},"hu":{"prompt":"Melyik csapat végzett a második helyen az 1980-as férfi-Eb döntője után?","options":["Belgium","Svédország","Horvátország","Németország"],"explanation":"A győztes NSZK, a vesztes Belgium volt. A döntő eredménye 2–1."}}},
  {"id":"euro-1984","category":"euro","difficulty":2,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the 1984 men’s EURO final, before any penalty shootout?","options":["2–0","0–0","3–1","2–1"],"explanation":"France beat Spain (2–0)."},"hu":{"prompt":"Mi volt az 1984-es férfi-Eb-döntő eredménye az esetleges tizenegyespárbaj előtt?","options":["2–0","0–0","3–1","2–1"],"explanation":"A győztes Franciaország, a vesztes Spanyolország volt. A döntő eredménye 2–0."}}},
  {"id":"euro-1988","category":"euro","difficulty":1,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing Soviet Union in the 1988 men’s EURO final?","options":["Netherlands","France","Uruguay","Brazil"],"explanation":"Netherlands beat Soviet Union (2–0)."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát az 1988-as férfi-Eb döntője után?","options":["Hollandia","Franciaország","Uruguay","Brazília"],"explanation":"A győztes Hollandia, a vesztes Szovjetunió volt. A döntő eredménye 2–0."}}},
  {"id":"euro-1992","category":"euro","difficulty":1,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 1992 men’s EURO?","options":["Denmark","England","Yugoslavia","Sweden"],"explanation":"Denmark beat Germany (2–0)."},"hu":{"prompt":"Ki nyerte az 1992-es férfi-Eb döntőjét?","options":["Dánia","Anglia","Jugoszlávia","Svédország"],"explanation":"A győztes Dánia, a vesztes Németország volt. A döntő eredménye 2–0."}}},
  {"id":"euro-1996","category":"euro","difficulty":1,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to Germany in the 1996 men’s EURO final?","options":["Czechia","Yugoslavia","Italy","Denmark"],"explanation":"Germany beat Czechia after extra time (2–1)."},"hu":{"prompt":"Melyik csapat végzett a második helyen az 1996-os férfi-Eb döntője után?","options":["Csehország","Jugoszlávia","Olaszország","Dánia"],"explanation":"A győztes Németország, a vesztes Csehország volt. Az eredmény hosszabbítás után 2–1."}}},
  {"id":"euro-2000","category":"euro","difficulty":2,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the 2000 men’s EURO final, before any penalty shootout?","options":["2–1","2–0","3–1","4–2"],"explanation":"France beat Italy after extra time (2–1)."},"hu":{"prompt":"Mi volt a 2000-es férfi-Eb-döntő eredménye az esetleges tizenegyespárbaj előtt?","options":["2–1","2–0","3–1","4–2"],"explanation":"A győztes Franciaország, a vesztes Olaszország volt. Az eredmény hosszabbítás után 2–1."}}},
  {"id":"euro-2004","category":"euro","difficulty":1,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing Portugal in the 2004 men’s EURO final?","options":["Greece","Argentina","Netherlands","Soviet Union"],"explanation":"Greece beat Portugal (1–0)."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát a 2004-es férfi-Eb döntője után?","options":["Görögország","Argentína","Hollandia","Szovjetunió"],"explanation":"A győztes Görögország, a vesztes Portugália volt. A döntő eredménye 1–0."}}},
  {"id":"euro-2008","category":"euro","difficulty":1,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 2008 men’s EURO?","options":["Spain","France","Sweden","Czechia"],"explanation":"Spain beat Germany (1–0)."},"hu":{"prompt":"Ki nyerte a 2008-as férfi-Eb döntőjét?","options":["Spanyolország","Franciaország","Svédország","Csehország"],"explanation":"A győztes Spanyolország, a vesztes Németország volt. A döntő eredménye 1–0."}}},
  {"id":"euro-2012","category":"euro","difficulty":1,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to Spain in the 2012 men’s EURO final?","options":["Italy","France","England","Hungary"],"explanation":"Spain beat Italy (4–0)."},"hu":{"prompt":"Melyik csapat végzett a második helyen a 2012-es férfi-Eb döntője után?","options":["Olaszország","Franciaország","Anglia","Magyarország"],"explanation":"A győztes Spanyolország, a vesztes Olaszország volt. A döntő eredménye 4–0."}}},
  {"id":"euro-2016","category":"euro","difficulty":2,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the 2016 men’s EURO final, before any penalty shootout?","options":["1–0","2–1","0–0","3–2"],"explanation":"Portugal beat France after extra time (1–0)."},"hu":{"prompt":"Mi volt a 2016-os férfi-Eb-döntő eredménye az esetleges tizenegyespárbaj előtt?","options":["1–0","2–1","0–0","3–2"],"explanation":"A győztes Portugália, a vesztes Franciaország volt. Az eredmény hosszabbítás után 1–0."}}},
  {"id":"euro-2020","category":"euro","difficulty":1,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing England in the 2020 men’s EURO final?","options":["Italy","Czechoslovakia","Hungary","Croatia"],"explanation":"Italy beat England on penalties after a 1–1 draw. The final was played in 2021."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát a 2020-as férfi-Eb döntője után?","options":["Olaszország","Csehszlovákia","Magyarország","Horvátország"],"explanation":"Olaszország tizenegyesekkel nyert. A párbaj előtt 1–1 volt az állás, az ellenfél Anglia. A döntőt 2021-ben játszották."}}},
  {"id":"euro-2024","category":"euro","difficulty":1,"source":"https://www.uefa.com/uefaeuro/history/news/0259-0e5e039dd8b6-ac24fc62a240-1000/","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 2024 men’s EURO?","options":["Spain","Denmark","Czechia","Soviet Union"],"explanation":"Spain beat England (2–1)."},"hu":{"prompt":"Ki nyerte a 2024-es férfi-Eb döntőjét?","options":["Spanyolország","Dánia","Csehország","Szovjetunió"],"explanation":"A győztes Spanyolország, a vesztes Anglia volt. A döntő eredménye 2–1."}}},
  {"id":"champions_league-1993","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 1993 Champions League?","options":["Marseille","Bayer Leverkusen","Barcelona","Liverpool"],"explanation":"Marseille beat AC Milan (1–0)."},"hu":{"prompt":"Ki nyerte az 1993-as Bajnokok Ligája döntőjét?","options":["Marseille","Bayer Leverkusen","Barcelona","Liverpool"],"explanation":"A győztes Marseille, a vesztes AC Milan volt. A döntő eredménye 1–0."}}},
  {"id":"champions_league-1994","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to AC Milan in the 1994 Champions League final?","options":["Barcelona","Liverpool","Inter","Bayer Leverkusen"],"explanation":"AC Milan beat Barcelona (4–0)."},"hu":{"prompt":"Melyik csapat végzett a második helyen az 1994-es Bajnokok Ligája döntője után?","options":["Barcelona","Liverpool","Inter","Bayer Leverkusen"],"explanation":"A győztes AC Milan, a vesztes Barcelona volt. A döntő eredménye 4–0."}}},
  {"id":"champions_league-1995","category":"champions_league","difficulty":2,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the 1995 Champions League final, before any penalty shootout?","options":["1–0","3–2","0–0","3–3"],"explanation":"Ajax beat AC Milan (1–0)."},"hu":{"prompt":"Mi volt az 1995-ös Bajnokok Ligája-döntő eredménye az esetleges tizenegyespárbaj előtt?","options":["1–0","3–2","0–0","3–3"],"explanation":"A győztes Ajax, a vesztes AC Milan volt. A döntő eredménye 1–0."}}},
  {"id":"champions_league-1996","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing Ajax in the 1996 Champions League final?","options":["Juventus","Bayern München","Arsenal","AC Milan"],"explanation":"Juventus beat Ajax on penalties after a 1–1 draw."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát az 1996-os Bajnokok Ligája döntője után?","options":["Juventus","Bayern München","Arsenal","AC Milan"],"explanation":"Juventus tizenegyesekkel nyert. A párbaj előtt 1–1 volt az állás, az ellenfél Ajax."}}},
  {"id":"champions_league-1997","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 1997 Champions League?","options":["Borussia Dortmund","Chelsea","Real Madrid","AC Milan"],"explanation":"Borussia Dortmund beat Juventus (3–1)."},"hu":{"prompt":"Ki nyerte az 1997-es Bajnokok Ligája döntőjét?","options":["Borussia Dortmund","Chelsea","Real Madrid","AC Milan"],"explanation":"A győztes Borussia Dortmund, a vesztes Juventus volt. A döntő eredménye 3–1."}}},
  {"id":"champions_league-1998","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to Real Madrid in the 1998 Champions League final?","options":["Juventus","Bayern München","Manchester United","Chelsea"],"explanation":"Real Madrid beat Juventus (1–0)."},"hu":{"prompt":"Melyik csapat végzett a második helyen az 1998-as Bajnokok Ligája döntője után?","options":["Juventus","Bayern München","Manchester United","Chelsea"],"explanation":"A győztes Real Madrid, a vesztes Juventus volt. A döntő eredménye 1–0."}}},
  {"id":"champions_league-1999","category":"champions_league","difficulty":2,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the 1999 Champions League final, before any penalty shootout?","options":["2–1","2–0","3–1","3–3"],"explanation":"Manchester United beat Bayern München (2–1)."},"hu":{"prompt":"Mi volt az 1999-es Bajnokok Ligája-döntő eredménye az esetleges tizenegyespárbaj előtt?","options":["2–1","2–0","3–1","3–3"],"explanation":"A győztes Manchester United, a vesztes Bayern München volt. A döntő eredménye 2–1."}}},
  {"id":"champions_league-2000","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing Valencia in the 2000 Champions League final?","options":["Real Madrid","Tottenham","Marseille","Manchester United"],"explanation":"Real Madrid beat Valencia (3–0)."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát a 2000-es Bajnokok Ligája döntője után?","options":["Real Madrid","Tottenham","Marseille","Manchester United"],"explanation":"A győztes Real Madrid, a vesztes Valencia volt. A döntő eredménye 3–0."}}},
  {"id":"champions_league-2001","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 2001 Champions League?","options":["Bayern München","Atlético Madrid","Bayer Leverkusen","Juventus"],"explanation":"Bayern München beat Valencia on penalties after a 1–1 draw."},"hu":{"prompt":"Ki nyerte a 2001-es Bajnokok Ligája döntőjét?","options":["Bayern München","Atlético Madrid","Bayer Leverkusen","Juventus"],"explanation":"Bayern München tizenegyesekkel nyert. A párbaj előtt 1–1 volt az állás, az ellenfél Valencia."}}},
  {"id":"champions_league-2002","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to Real Madrid in the 2002 Champions League final?","options":["Bayer Leverkusen","Bayern München","Manchester United","Liverpool"],"explanation":"Real Madrid beat Bayer Leverkusen (2–1)."},"hu":{"prompt":"Melyik csapat végzett a második helyen a 2002-es Bajnokok Ligája döntője után?","options":["Bayer Leverkusen","Bayern München","Manchester United","Liverpool"],"explanation":"A győztes Real Madrid, a vesztes Bayer Leverkusen volt. A döntő eredménye 2–1."}}},
  {"id":"champions_league-2003","category":"champions_league","difficulty":2,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the 2003 Champions League final, before any penalty shootout?","options":["0–0","3–2","1–0","2–1"],"explanation":"AC Milan beat Juventus on penalties after a 0–0 draw."},"hu":{"prompt":"Mi volt a 2003-as Bajnokok Ligája-döntő eredménye az esetleges tizenegyespárbaj előtt?","options":["0–0","3–2","1–0","2–1"],"explanation":"AC Milan tizenegyesekkel nyert. A párbaj előtt 0–0 volt az állás, az ellenfél Juventus."}}},
  {"id":"champions_league-2004","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing Monaco in the 2004 Champions League final?","options":["Porto","Paris Saint-Germain","Juventus","Arsenal"],"explanation":"Porto beat Monaco (3–0)."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát a 2004-es Bajnokok Ligája döntője után?","options":["Porto","Paris Saint-Germain","Juventus","Arsenal"],"explanation":"A győztes Porto, a vesztes Monaco volt. A döntő eredménye 3–0."}}},
  {"id":"champions_league-2005","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 2005 Champions League?","options":["Liverpool","Bayer Leverkusen","Bayern München","Atlético Madrid"],"explanation":"Liverpool beat AC Milan on penalties after a 3–3 draw."},"hu":{"prompt":"Ki nyerte a 2005-ös Bajnokok Ligája döntőjét?","options":["Liverpool","Bayer Leverkusen","Bayern München","Atlético Madrid"],"explanation":"Liverpool tizenegyesekkel nyert. A párbaj előtt 3–3 volt az állás, az ellenfél AC Milan."}}},
  {"id":"champions_league-2006","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to Barcelona in the 2006 Champions League final?","options":["Arsenal","Valencia","Manchester United","Tottenham"],"explanation":"Barcelona beat Arsenal (2–1)."},"hu":{"prompt":"Melyik csapat végzett a második helyen a 2006-os Bajnokok Ligája döntője után?","options":["Arsenal","Valencia","Manchester United","Tottenham"],"explanation":"A győztes Barcelona, a vesztes Arsenal volt. A döntő eredménye 2–1."}}},
  {"id":"champions_league-2008","category":"champions_league","difficulty":2,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the 2008 Champions League final, before any penalty shootout?","options":["1–1","4–2","0–0","2–1"],"explanation":"Manchester United beat Chelsea on penalties after a 1–1 draw."},"hu":{"prompt":"Mi volt a 2008-as Bajnokok Ligája-döntő eredménye az esetleges tizenegyespárbaj előtt?","options":["1–1","4–2","0–0","2–1"],"explanation":"Manchester United tizenegyesekkel nyert. A párbaj előtt 1–1 volt az állás, az ellenfél Chelsea."}}},
  {"id":"champions_league-2010","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing Bayern München in the 2010 Champions League final?","options":["Inter","AC Milan","Marseille","Monaco"],"explanation":"Inter beat Bayern München (2–0)."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát a 2010-es Bajnokok Ligája döntője után?","options":["Inter","AC Milan","Marseille","Monaco"],"explanation":"A győztes Inter, a vesztes Bayern München volt. A döntő eredménye 2–0."}}},
  {"id":"champions_league-2014","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Who won the 2014 Champions League?","options":["Real Madrid","Inter","Ajax","Arsenal"],"explanation":"Real Madrid beat Atlético Madrid after extra time (4–1)."},"hu":{"prompt":"Ki nyerte a 2014-es Bajnokok Ligája döntőjét?","options":["Real Madrid","Inter","Ajax","Arsenal"],"explanation":"A győztes Real Madrid, a vesztes Atlético Madrid volt. Az eredmény hosszabbítás után 4–1."}}},
  {"id":"champions_league-2019","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Which team lost to Liverpool in the 2019 Champions League final?","options":["Tottenham","Bayern München","AC Milan","Inter"],"explanation":"Liverpool beat Tottenham (2–0)."},"hu":{"prompt":"Melyik csapat végzett a második helyen a 2019-es Bajnokok Ligája döntője után?","options":["Tottenham","Bayern München","AC Milan","Inter"],"explanation":"A győztes Liverpool, a vesztes Tottenham volt. A döntő eredménye 2–0."}}},
  {"id":"champions_league-2020","category":"champions_league","difficulty":2,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"What was the score in the 2020 Champions League final, before any penalty shootout?","options":["1–0","4–2","3–1","3–2"],"explanation":"Bayern München beat Paris Saint-Germain (1–0)."},"hu":{"prompt":"Mi volt a 2020-as Bajnokok Ligája-döntő eredménye az esetleges tizenegyespárbaj előtt?","options":["1–0","4–2","3–1","3–2"],"explanation":"A győztes Bayern München, a vesztes Paris Saint-Germain volt. A döntő eredménye 1–0."}}},
  {"id":"champions_league-2023","category":"champions_league","difficulty":1,"source":"https://editorial.uefa.com/resources/0282-18407a7a3056-fed61d05639b-1000/ucl_202223_finals_md13.pdf","active":true,"correct":0,"translations":{"en":{"prompt":"Who lifted the trophy after facing Inter in the 2023 Champions League final?","options":["Manchester City","Porto","Valencia","AC Milan"],"explanation":"Manchester City beat Inter (1–0)."},"hu":{"prompt":"Melyik csapat emelhette fel a trófeát a 2023-as Bajnokok Ligája döntője után?","options":["Manchester City","Porto","Valencia","AC Milan"],"explanation":"A győztes Manchester City, a vesztes Inter volt. A döntő eredménye 1–0."}}}
]
$questions$::jsonb);
