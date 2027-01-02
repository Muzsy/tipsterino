{{flutter_js}}
{{flutter_build_config}}

// Letters and emoji missing from the app's own font are downloaded when needed.
// On the website that goes through our server (deploy/supabase/tipsterino.Caddyfile), so
// that Google does not see the visitors. A development server has no such path.
const isLocal = ['localhost', '127.0.0.1'].includes(location.hostname);
const config = isLocal ? {} : { fontFallbackBaseUrl: '/fallback-fonts/' };

// When WebGL is unavailable (webGLVersion == -1), CanvasKit falls back to CPU
// rendering, where MakeLazyImageFromTextureSource only implements GPU
// makeTexture() and draws nothing. Read pixels via a 2D canvas into MakeImage
// instead so all WebP/PNG assets render in CPU-only browsers too.
const hasWebGL = (() => {
  try {
    const probe = document.createElement('canvas');
    probe.width = 1;
    probe.height = 1;
    return !!(probe.getContext('webgl2') || probe.getContext('webgl'));
  } catch {
    return false;
  }
})();

const patchCpuImages = (ck) => {
  if (hasWebGL || !ck || ck._cpuImagePatched) return;
  ck._cpuImagePatched = true;
  let scratch;
  ck.MakeLazyImageFromTextureSource = (src, info) => {
    const width =
      (info && info.width) ||
      src.naturalWidth ||
      src.displayWidth ||
      src.videoWidth ||
      src.width;
    const height =
      (info && info.height) ||
      src.naturalHeight ||
      src.displayHeight ||
      src.videoHeight ||
      src.height;
    if (!width || !height) return null;
    scratch ||= document.createElement('canvas');
    scratch.width = width;
    scratch.height = height;
    const ctx = scratch.getContext('2d', { willReadFrequently: true });
    ctx.clearRect(0, 0, width, height);
    ctx.drawImage(src, 0, 0, width, height);
    const pixels = ctx.getImageData(0, 0, width, height).data;
    if (src && src.constructor && src.constructor.name === 'VideoFrame') {
      src.close();
    }
    return ck.MakeImage(
      {
        width,
        height,
        alphaType: ck.AlphaType.Unpremul,
        colorType: ck.ColorType.RGBA_8888,
        colorSpace: ck.ColorSpace.SRGB,
      },
      pixels,
      width * 4,
    );
  };
};

_flutter.loader.load({
  config,
  onEntrypointLoaded: async (engineInitializer) => {
    if (!hasWebGL && window.flutterCanvasKitLoaded) {
      patchCpuImages(await window.flutterCanvasKitLoaded);
    }
    const appRunner = await engineInitializer.initializeEngine(config);
    patchCpuImages(window.flutterCanvasKit);
    // startup-guard.js removes the loading screen at the first frame.
    await appRunner.runApp();
  },
});
