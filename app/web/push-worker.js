// Shows the notifications that arrive while the website is closed, and opens
// what they are about. Registered by lib/src/core/browser/push_browser_web.dart
// when somebody switches them on. The texts come from the server
// (supabase/functions/send-push). See docs/core_logic/push.md
//
// It must not handle "fetch": the browser loads the website as without it.

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (event) => event.waitUntil(self.clients.claim()));

const pages = () => self.clients.matchAll({ type: 'window', includeUncontrolled: true });

// Apple takes the permission away from a site that stays silent, even if the
// site is on the screen.
const maySkip = /Chrome\/|Firefox\//.test(self.navigator.userAgent);

self.addEventListener('push', (event) => {
  const { title, body, path, tag } = event.data.json();
  event.waitUntil((async () => {
    // The open page shows its own notice.
    if (maySkip && (await pages()).some((page) => page.focused && page.visibilityState === 'visible')) return;
    // The tag alone does not replace the earlier one on every iPhone.
    // https://bugs.webkit.org/show_bug.cgi?id=258922
    const earlier = await self.registration.getNotifications({ tag }).catch(() => []);
    for (const notification of earlier) notification.close();
    await self.registration.showNotification(title, {
      body,
      tag,
      renotify: true,
      icon: 'icons/Icon-192.png',
      data: { path },
    });
  })());
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const { path } = event.notification.data;
  event.waitUntil((async () => {
    // The legal pages are on the same site, but are not the app: only their
    // addresses end with a slash.
    const app = (await pages()).find((page) => {
      const { pathname } = new URL(page.url);
      return pathname === '/' || !pathname.endsWith('/');
    });
    if (!app) return self.clients.openWindow(path);
    app.postMessage({ openPath: path });
    await app.focus();
  })());
});
