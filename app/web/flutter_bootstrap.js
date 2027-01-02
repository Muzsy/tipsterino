{{flutter_js}}
{{flutter_build_config}}

// Letters and emoji missing from the app's own font are downloaded when needed.
// On the website that goes through our server (deploy/supabase/tipsterino.Caddyfile), so
// that Google does not see the visitors. A development server has no such path.
const isLocal = ['localhost', '127.0.0.1'].includes(location.hostname);
// Full CanvasKit ships Skia's own WebP/PNG decoder so images still render when
// desktop Chrome falls back to CPU-only rendering (webGLVersion == -1).
const config = {
  canvasKitVariant: 'full',
  ...(isLocal ? {} : { fontFallbackBaseUrl: '/fallback-fonts/' }),
};

_flutter.loader.load({
  config,
  onEntrypointLoaded: async (engineInitializer) => {
    const appRunner = await engineInitializer.initializeEngine(config);
    // startup-guard.js removes the loading screen at the first frame.
    await appRunner.runApp();
  },
});
