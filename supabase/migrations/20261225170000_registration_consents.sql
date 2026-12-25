-- Registration needs the 18+ statement and the acceptance of the terms and of
-- the privacy policy. Without them no account is created.
-- Contract is verified by supabase/sql_checks/registration_v2_profiles_rls_trigger_checks.sql.

alter table public.profiles add column consented_at timestamptz;

comment on column public.profiles.consented_at is
  'When the user stated to be 18+ and accepted the terms and the privacy policy. Null for accounts created before this was recorded.';

-- Supabase grants every privilege on new tables by default, which let users
-- rewrite their nickname. Only the avatar may change.
revoke all on table public.profiles from public, anon, authenticated;
grant select on table public.profiles to authenticated;
grant update (avatar_key) on table public.profiles to authenticated;

create or replace function public.create_profile_on_signup()
  returns trigger
  language plpgsql
  security definer
  set search_path = public, auth
  as $$
begin
  if (new.raw_user_meta_data ->> 'nickname') is null
     or (new.raw_user_meta_data ->> 'avatar_key') is null then
    raise exception 'Missing nickname/avatar_key in user metadata';
  end if;

  if (new.raw_user_meta_data -> 'consents') @> '["adult", "terms", "privacy"]'::jsonb
     is not true then
    raise exception 'Missing consents in user metadata';
  end if;

  insert into public.profiles(id, nickname, avatar_key, consented_at)
  values (
    new.id,
    lower(new.raw_user_meta_data ->> 'nickname'),
    new.raw_user_meta_data ->> 'avatar_key',
    now()
  );

  return new;
end;
$$;
