-- Monthly gifts and the badge of the members. A gift is a picture or a scene after
-- a won challenge, never an advantage, and never random.
-- Contract is verified by supabase/sql_checks/gifts_checks.sql.
-- See docs/core_logic/gifts.md.
-- Hidden until monthly_gifts_enabled. Clients have no privilege on the tables.

insert into public.app_settings (key, value, min_value, max_value, description, tester_mode)
values
  ('monthly_gifts_enabled', 0, 0, 2, 'Havi ajándék és klubtag jelvény (0 = ki, 1 = be, 2 = csak a tesztelőknek)', true);

-- The app has the name and the drawing of every code, and leaves out what it does
-- not know.
create table public.monthly_gifts (
  code text primary key check (code ~ '^gift_[a-z0-9]{2,30}$'),
  -- The first day of the month.
  month date not null unique check (extract(day from month) = 1),
  kind text not null check (kind in ('avatar', 'celebration'))
);
insert into public.monthly_gifts (month, kind, code) values
  ('2027-01-01', 'avatar', 'gift_polar'),
  ('2027-02-01', 'celebration', 'gift_slide'),
  ('2027-03-01', 'avatar', 'gift_panda'),
  ('2027-04-01', 'celebration', 'gift_ducks'),
  ('2027-05-01', 'avatar', 'gift_lion'),
  ('2027-06-01', 'celebration', 'gift_seal'),
  ('2027-07-01', 'avatar', 'gift_tiger');

-- Kept for good, also after the membership.
create table public.user_gifts (
  user_id uuid not null references public.profiles (id) on delete cascade,
  gift_code text not null references public.monthly_gifts (code),
  created_at timestamptz not null default now(),
  -- Null: the user has not decided yet what to do with it.
  opened_at timestamptz,
  primary key (user_id, gift_code)
);
create index user_gifts_gift_code_idx on public.user_gifts (gift_code);

-- One row for each month of a membership. The payment will write it; a longer
-- subscription may write months ahead. Nobody has any during the beta.
create table public.club_months (
  user_id uuid not null references public.profiles (id) on delete cascade,
  month date not null check (extract(day from month) = 1),
  primary key (user_id, month)
);

create table public.club_looks (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  celebration text,
  is_badge_hidden boolean not null default false,
  foreign key (user_id, celebration) references public.user_gifts (user_id, gift_code) on delete cascade
);

alter table public.monthly_gifts enable row level security;
alter table public.user_gifts enable row level security;
alter table public.club_months enable row level security;
alter table public.club_looks enable row level security;
revoke all on table public.monthly_gifts, public.user_gifts, public.club_months, public.club_looks
  from public, anon, authenticated, service_role;

-- The month that it is in Hungary.
create function public.gift_month()
returns date
language sql
stable
set search_path = ''
as $$
  select date_trunc('month', now() at time zone 'Europe/Budapest')::date;
$$;

-- Who gets the gift of this month: everybody for now. When the membership starts,
-- this is the only place to change: "exists a club month for this month".
create function public.gets_monthly_gift(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.setting_on_for('monthly_gifts_enabled', p_user_id);
$$;

-- An avatar that is a gift belongs to those who got it. The column is written by
-- the client itself.
create function public.check_gift_avatar()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.user_gifts u join public.monthly_gifts g on g.code = u.gift_code
     where u.user_id = new.id and g.code = new.avatar_key and g.kind = 'avatar') then
    raise exception 'avatar_not_owned' using errcode = '22023';
  end if;
  return new;
end;
$$;
create trigger profiles_check_gift_avatar_insert before insert on public.profiles
  for each row when (new.avatar_key like 'gift\_%')
  execute function public.check_gift_avatar();
create trigger profiles_check_gift_avatar_update before update of avatar_key on public.profiles
  for each row when (new.avatar_key like 'gift\_%' and new.avatar_key is distinct from old.avatar_key)
  execute function public.check_gift_avatar();

-- Gives the gift of this month and of every month of membership that is missing,
-- then answers with the gifts of this year and with what the user has:
-- {"club_months", "is_member", "is_badge_hidden",
--  "gifts": [{"code", "kind", "month", "is_owned", "is_new", "is_used"}]}.
-- Null while switched off.
create function public.get_my_gifts()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_month date := public.gift_month();
begin
  if v_user is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if not public.setting_on_for('monthly_gifts_enabled', v_user) then
    return null;
  end if;
  insert into public.user_gifts (user_id, gift_code)
  select v_user, g.code
    from public.monthly_gifts g
   where (g.month = v_month and public.gets_monthly_gift(v_user))
      or (g.month <= v_month and exists (
           select 1 from public.club_months c where c.user_id = v_user and c.month = g.month))
  on conflict do nothing;
  return jsonb_build_object(
    'club_months', (select count(*) from public.club_months where user_id = v_user and month <= v_month),
    'is_member', exists (select 1 from public.club_months where user_id = v_user and month = v_month),
    'is_badge_hidden', coalesce((select l.is_badge_hidden from public.club_looks l where l.user_id = v_user), false),
    'gifts', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'code', g.code,
               'kind', g.kind,
               'month', g.month,
               'is_owned', u.user_id is not null,
               'is_new', u.user_id is not null and u.opened_at is null,
               'is_used', coalesce(g.code in (p.avatar_key, l.celebration), false))
               order by g.month), '[]')
        from public.monthly_gifts g
        join public.profiles p on p.id = v_user
        left join public.user_gifts u on u.user_id = v_user and u.gift_code = g.code
        left join public.club_looks l on l.user_id = v_user
       where u.user_id is not null
          -- In December the next year is near.
          or (g.month >= date_trunc('year', v_month) and g.month < v_month + interval '12 months')));
end;
$$;

-- Puts an own gift on, or with false only takes note of it. A celebration is taken
-- off by that too; an avatar is replaced by another one.
create function public.use_gift(p_code text, p_use boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_kind text;
begin
  if v_user is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  update public.user_gifts u
     set opened_at = coalesce(u.opened_at, now())
    from public.monthly_gifts g
   where u.user_id = v_user and u.gift_code = p_code and g.code = u.gift_code
  returning g.kind into v_kind;
  if v_kind is null then
    raise exception 'invalid_gift' using errcode = '22023';
  end if;
  if v_kind = 'avatar' then
    if p_use then
      update public.profiles set avatar_key = p_code where id = v_user;
    end if;
    return;
  end if;
  if p_use then
    insert into public.club_looks (user_id, celebration) values (v_user, p_code)
    on conflict (user_id) do update set celebration = excluded.celebration;
    -- Only one is played.
    update public.shop_looks set celebration = null where user_id = v_user;
  else
    update public.club_looks set celebration = null where user_id = v_user and celebration = p_code;
  end if;
end;
$$;

-- The other way round: the one from the shop that is put on replaces the gift.
create function public.replace_gift_celebration()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.club_looks set celebration = null where user_id = new.user_id;
  return null;
end;
$$;
create trigger shop_looks_replace_gift after insert or update of celebration on public.shop_looks
  for each row when (new.celebration is not null)
  execute function public.replace_gift_celebration();

create function public.set_club_badge_hidden(p_hidden boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  insert into public.club_looks (user_id, is_badge_hidden) values (auth.uid(), p_hidden)
  on conflict (user_id) do update set is_badge_hidden = excluded.is_badge_hidden;
end;
$$;

-- The months behind the badge on a profile, breaks left out. Null for whoever is
-- not a member now, hides it, or is blocked.
create function public.get_club_badge(p_user_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select count(*)::integer
    from public.club_months c
   where c.user_id = p_user_id and c.month <= public.gift_month()
     and public.setting_on_for('monthly_gifts_enabled', auth.uid())
     and (p_user_id = auth.uid() or exists (select 1 from public.public_profiles p where p.id = p_user_id))
     and not exists (select 1 from public.club_looks l where l.user_id = p_user_id and l.is_badge_hidden)
  having bool_or(c.month = public.gift_month());
$$;

-- The same as before, with the gift that the winner celebrates with. It does not
-- need the shop.
create or replace function public.get_challenge(p_challenge_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.challenge_to_json(c, auth.uid())
         || jsonb_build_object(
              'style', public.challenge_style(c, auth.uid()),
              'gift_celebration', (
                select l.celebration
                  from public.challenge_participants p
                  join public.club_looks l on l.user_id = p.user_id
                 where p.challenge_id = c.id and p.side = c.winner_side
                   and public.setting_on_for('monthly_gifts_enabled', auth.uid())))
    from public.challenges c where c.id = p_challenge_id;
$$;

revoke all on function
  public.gift_month(),
  public.gets_monthly_gift(uuid),
  public.check_gift_avatar(),
  public.replace_gift_celebration(),
  public.get_my_gifts(),
  public.use_gift(text, boolean),
  public.set_club_badge_hidden(boolean),
  public.get_club_badge(uuid)
  from public, anon, authenticated, service_role;
grant execute on function
  public.get_my_gifts(),
  public.use_gift(text, boolean),
  public.set_club_badge_hidden(boolean),
  public.get_club_badge(uuid)
  to authenticated;
