// Keeps the browser's offer to install the website until the player asks for it in
// the settings. It can come before the app has started. iPhones and Firefox have none.
(() => {
  let offer;

  window.addEventListener('beforeinstallprompt', (event) => {
    // The browser would show its own banner over the app.
    event.preventDefault();
    offer = event;
  });
  window.addEventListener('appinstalled', () => { offer = undefined; });

  window.installPrompt = {
    isReady: () => offer !== undefined,
    // Works only right after a tap, and once for each offer.
    show: async () => {
      const current = offer;
      offer = undefined;
      await current.prompt();
      return (await current.userChoice).outcome === 'accepted';
    },
  };
})();
