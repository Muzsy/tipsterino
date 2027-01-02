-- The exported objects use the same format as admin_import_football_quiz.
create function public.admin_export_football_quiz()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_staff(true);

  return (
    select coalesce(jsonb_agg(
      jsonb_build_object(
        'id', q.id,
        'category', q.category,
        'difficulty', q.difficulty,
        'source', q.source,
        'active', q.active,
        'translations', q.translations,
        'correct', q.correct
      ) || case
        when e.edition is not null then jsonb_build_object('team_edition', e.edition)
        else '{}'::jsonb
      end order by q.id
    ), '[]'::jsonb)
    from football_quiz.questions q
    left join football_quiz.question_team_editions e on e.question = q.id
  );
end;
$$;

revoke all on function public.admin_export_football_quiz()
  from public, anon, authenticated, service_role;
grant execute on function public.admin_export_football_quiz() to authenticated;
