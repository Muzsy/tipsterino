-- Forgets browsers that are gone without a word. Deleting the icon of an iPhone
-- deletes the subscription on the phone only: Apple goes on accepting what is sent
-- to it, for as long as it likes. See docs/core_logic/push.md.
--
-- A browser now tells every time the website is opened that it is still there. One
-- that was silent for 30 days, while another browser of the same user was not, is
-- forgotten. If it was only in a drawer, it comes back when it opens the website.

-- The older addresses at Apple of the same user. A phone or tablet that is still
-- in use saves its address again when it opens the website.
delete from public.push_subscriptions s
 where s.endpoint ~ '^https://[a-z0-9.-]*push\.apple\.com/'
   and exists (
     select 1 from public.push_subscriptions n
      where n.user_id = s.user_id and n.created_at > s.created_at
        and n.endpoint ~ '^https://[a-z0-9.-]*push\.apple\.com/');

alter table public.push_subscriptions
  -- The last day the website was opened in this browser. No more exact than that.
  add column seen_on date not null default current_date;
update public.push_subscriptions set seen_on = created_at::date;

-- The same as before, with the day.
create or replace function public.save_push_subscription(p_endpoint text, p_p256dh text, p_auth text, p_locale text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'not_authenticated' using errcode = '42501';
  end if;
  if public.app_setting('push_enabled') = 0 then
    raise exception 'push_disabled' using errcode = '55000';
  end if;
  -- The server sends requests to this address, so it has to be one of the
  -- browser makers: Google, Mozilla, Apple or Microsoft.
  if p_endpoint is null or length(p_endpoint) > 1000
     or p_endpoint !~ '^https://(fcm\.googleapis\.com|([a-z0-9-]+\.)*(push\.services\.mozilla\.com|push\.apple\.com|notify\.windows\.com))/[!-~]+$'
     or p_p256dh is null or p_p256dh !~ '^[A-Za-z0-9_-]{87}$'
     or p_auth is null or p_auth !~ '^[A-Za-z0-9_-]{22}$'
     or p_locale is null or p_locale !~ '^[a-z]{2}$' then
    raise exception 'invalid_subscription' using errcode = '22023';
  end if;
  insert into public.push_subscriptions as s (endpoint, user_id, p256dh, auth, locale)
  values (p_endpoint, v_user_id, p_p256dh, p_auth, p_locale)
  on conflict (endpoint) do update
    set user_id = excluded.user_id, p256dh = excluded.p256dh, auth = excluded.auth,
        locale = excluded.locale, created_at = now(), seen_on = current_date;
  -- Nobody uses more browsers. Old ones may never tell that they are gone.
  delete from public.push_subscriptions
   where user_id = v_user_id
     and endpoint not in (
       select s.endpoint from public.push_subscriptions s
        where s.user_id = v_user_id
        order by s.created_at desc, s.endpoint = p_endpoint desc
        limit 10);
end;
$$;

-- The browser says that it is there. False if it belongs to somebody else. An
-- address that was forgotten meanwhile is saved again: a browser gives up its
-- address on signing out and on switching off, so the user still wants it.
create function public.confirm_push_subscription(p_endpoint text, p_p256dh text, p_auth text, p_locale text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
begin
  if exists (select 1 from public.push_subscriptions s
              where s.endpoint = p_endpoint and s.user_id is distinct from v_user_id) then
    return false;
  end if;
  update public.push_subscriptions
     set seen_on = current_date,
         locale = case when p_locale ~ '^[a-z]{2}$' then p_locale else locale end
   where endpoint = p_endpoint;
  if not found then
    perform public.save_push_subscription(p_endpoint, p_p256dh, p_auth, p_locale);
  end if;
  delete from public.push_subscriptions
   where user_id = v_user_id and seen_on < current_date - 30;
  return true;
end;
$$;

-- The same as before, for pages that were opened before this release.
create or replace function public.check_push_subscription(p_endpoint text, p_locale text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.push_subscriptions
     set seen_on = current_date,
         locale = case when p_locale ~ '^[a-z]{2}$' then p_locale else locale end
   where endpoint = p_endpoint and user_id = auth.uid();
  return found;
end;
$$;

revoke all on function public.confirm_push_subscription(text, text, text, text)
  from public, anon, authenticated, service_role;
grant execute on function public.confirm_push_subscription(text, text, text, text) to authenticated;
