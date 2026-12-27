-- The privacy notice covers the notifications now (site/pages/adatkezeles.html).
update public.app_settings set value = 1 where key = 'push_enabled';
