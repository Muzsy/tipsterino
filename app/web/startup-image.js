// The picture that an iPhone shows while it opens the website from the home
// screen, before the first answer of the server. Without it the screen is black.
// The iPhone saves it together with the icon, so it has to be on the page when the
// player adds the icon. It is drawn here because it must have the exact size of the
// screen, and because nothing has to be downloaded this way: a site with a password
// could refuse that. It looks like the loading screen in index.html.
(async () => {
  // Only iPhones and iPads know this property. It is true in the opened app.
  if (navigator.standalone !== false) return;

  // The app removes the loading screen, so everything is read from it first.
  const svg = document.querySelector('#loading svg');
  const size = svg.width.baseVal.value;
  const middle = document.getElementById('loading').getBoundingClientRect();
  const top = svg.getBoundingClientRect().top - middle.top - middle.height / 2;
  const { fontFamily } = getComputedStyle(svg);
  const logo = new Image(size, size);
  logo.src = `data:image/svg+xml,${encodeURIComponent(svg.outerHTML)}`;
  await logo.decode();

  const { width, height } = screen;
  const ratio = devicePixelRatio;
  // The same colors as in index.html.
  for (const [scheme, background, color] of [['light', '#ffffff', '#14204a'], ['dark', '#10183a', '#ffd02e']]) {
    const canvas = document.createElement('canvas');
    canvas.width = Math.round(width * ratio);
    canvas.height = Math.round(height * ratio);
    const draw = canvas.getContext('2d');
    draw.scale(ratio, ratio);
    draw.fillStyle = background;
    draw.fillRect(0, 0, width, height);
    draw.drawImage(logo, (width - size) / 2, height / 2 + top, size, size);
    draw.fillStyle = color;
    draw.font = `700 24px ${fontFamily}`;
    draw.textAlign = 'center';
    draw.textBaseline = 'middle';
    // 24 is the gap under the logo, and half of a line of text is 14.
    draw.fillText('Tipsterino', width / 2, height / 2 + top + size + 24 + 14);

    const link = document.createElement('link');
    link.rel = 'apple-touch-startup-image';
    link.media = `(orientation: portrait) and (prefers-color-scheme: ${scheme})`;
    link.href = canvas.toDataURL('image/png');
    document.head.append(link);
  }
})();
