-- Live updates of the notices, so that the app can show a new one at once.
-- RLS applies to them: everybody only gets the own rows.
do $$
begin
  if not exists (
    select 1
      from pg_publication_tables
     where pubname = 'supabase_realtime'
       and schemaname = 'public'
       and tablename = 'user_events'
  ) then
    alter publication supabase_realtime add table public.user_events;
  end if;
end;
$$;
