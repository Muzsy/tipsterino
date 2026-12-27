// Keeps the player from being left with an empty page. See docs/setup/web_release.md

// Outside the app, so its own translations are not available here. A new language
// of the app needs a line here and in error.html too.
const stuckTexts = {
  hu: ['Elakadt a betöltés. Töltsd újra, és játssz tovább.', 'Újratöltöm'],
  en: ['Loading got stuck. Reload and play on.', 'Reload'],
};

(() => {
  const loading = document.getElementById('loading');
  // index.html shows it by itself if the app has not started after a while.
  const stuck = document.getElementById('stuck');
  const button = stuck.querySelector('a');

  // The language chosen in the app (display_settings.dart), then the browser's.
  let chosen;
  try {
    chosen = JSON.parse(localStorage.getItem('flutter.display_locale'));
  } catch { /* Storage is switched off. */ }
  const language = [chosen, ...navigator.languages]
    .map((code) => code?.split('-')[0])
    .find((code) => code in stuckTexts) ?? 'en';
  stuck.lang = language;
  [stuck.querySelector('p').textContent, button.textContent] = stuckTexts[language];
  button.addEventListener('click', (event) => {
    // Without this the link opens the home screen of the app.
    event.preventDefault();
    location.reload();
  });

  let started = false;
  const showStuck = () => stuck.classList.add('now');
  // Also hears scripts that could not be downloaded.
  window.addEventListener('error', () => started || showStuck(), true);
  window.addEventListener('unhandledrejection', () => started || showStuck());
  window.addEventListener('flutter-first-frame', () => {
    started = true;
    loading.remove();
    stuck.remove();
    stuck.classList.remove('now');
  }, { once: true });

  // The system can take the graphics context away from a page in the background.
  // Flutter does not recover from that in Safari and the page stays empty, so it
  // has to be loaded again. The address and the started slip are kept.
  const key = 'graphics_lost_at';
  let lost = false;

  const recover = async () => {
    if (document.hidden) return;
    let online = false;
    try {
      // Reloading without a connection would leave an empty page again.
      online = (await fetch('version.json', { cache: 'no-store' })).ok;
    } catch { /* No connection. */ }
    if (online) return location.reload();
    showStuck();
    setTimeout(recover, 5000);
  };

  const onLost = () => {
    if (lost) return;
    lost = true;
    document.body.append(loading, stuck);
    let last = 0;
    try {
      last = Number(sessionStorage.getItem(key));
      sessionStorage.setItem(key, Date.now());
    } catch { /* Storage is switched off. */ }
    // Lost again right after a reload: the player decides about the next one.
    if (Date.now() - last < 30000) return showStuck();
    document.addEventListener('visibilitychange', recover);
    recover();
  };

  // The event does not leave the canvas, which only Flutter knows.
  for (const type of [window.HTMLCanvasElement, window.OffscreenCanvas]) {
    if (!type) continue;
    const { getContext } = type.prototype;
    type.prototype.getContext = function (kind, ...rest) {
      const context = getContext.call(this, kind, ...rest);
      if (context && /webgl/.test(kind)) this.addEventListener('webglcontextlost', onLost);
      return context;
    };
  }
})();
