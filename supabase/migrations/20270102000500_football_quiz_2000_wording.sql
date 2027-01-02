-- Keep the question conversational without a literal trophy nickname or a calendar claim.
update football_quiz.questions
   set translations = jsonb_set(
     jsonb_set(translations, '{en,prompt}', to_jsonb('So, who took home the trophy after the 2000 Champions League final?'::text)),
     '{hu,prompt}', to_jsonb('Na, kinek jutott a kupa a 2000-es BL-döntőben?'::text)
   )
 where id = 'champions_league-2000'
   and translations->'en'->>'prompt' = 'New millennium, same big ears. Who won the 2000 Champions League final?'
   and translations->'hu'->>'prompt' = 'Új évezred, régi nagyfülű. Ki nyerte a 2000-es BL-döntőt?';
