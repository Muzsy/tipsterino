#!/usr/bin/env node
// Draws what a designed shirt is put together from, app/assets/shirts/parts/: the body,
// the sleeves and the patterns are white, the app colours them, and the shade is over
// all of them. The _small ones are for where a shirt is a small picture. Run it after a
// change here; it needs Playwright with Chromium. See docs/core_logic/shirts.md
import { mkdirSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const { chromium } = createRequire(import.meta.url)('playwright');
const folder = fileURLToPath(new URL('../app/assets/shirts/parts/', import.meta.url));

const outline =
  'M68 20 34 34Q24 39 20 50L6 88 39 102 48 84V196Q100 210 152 196V84' +
  'L161 102 194 88 180 50Q176 39 166 34L132 20Q100 40 68 20Z';
const sleeves = 'M0 0H60L48 84 39 104 0 110ZM200 0H140L152 84 161 104 200 110Z';
const cuffs = 'M0 80 42 97 38 108-4 92ZM200 80 158 97 162 108 204 92Z';
const collar = 'M68 20Q100 40 132 20L126 15Q100 28 74 15Z';
// The same as shirtOutline in shirt_colors.dart.
const line = '#14204A';

const onCircle = (degrees) => {
  const angle = (degrees * Math.PI) / 180;
  return `${100 + 260 * Math.cos(angle)} ${118 + 260 * Math.sin(angle)}`;
};
const range = (length) => Array.from({ length }, (_, i) => i);

// The names are those of ShirtPattern.
const patterns = {
  stripes: [51, 79, 107, 135].map((x) => `<rect x="${x}" width="14" height="220"/>`).join(''),
  hoops: [47, 83, 119, 155, 191].map((y) => `<rect y="${y}" width="200" height="18"/>`).join(''),
  halves: '<rect x="100" width="100" height="220"/>',
  sash: '<path d="M40 40 76 14 160 176V214H140Z"/>',
  checks: range(64)
    .map((i) => [i % 8, i >> 3])
    .filter(([column, row]) => (column + row) % 2)
    .map(([x, y]) => `<rect x="${x * 26 - 4}" y="${y * 26 + 4}" width="26" height="26"/>`)
    .join(''),
  chevron: '<path d="M30 40 100 118 170 40V72L100 150 30 72Z"/>',
  band: '<rect y="92" width="200" height="38"/>',
  lightning:
    '<path d="M0 104 34 84 62 112 90 82 118 112 146 82 172 108 200 88V128' +
    'L172 146 146 120 118 150 90 120 62 150 34 122 0 142Z"/>',
  rays: range(12)
    .map((i) => `<path d="M100 118 ${onCircle(i * 30)} ${onCircle(i * 30 + 15)}Z"/>`)
    .join(''),
};

const inside = (content) => `<g clip-path="url(#c)">${content}</g>`;
const details =
  '<g fill="none" stroke="#000" stroke-linecap="round" stroke-opacity=".16" stroke-width="3">' +
  '<path d="M50 88Q60 104 56 128M150 88Q140 104 144 128M56 172Q74 184 96 182' +
  'M146 168Q130 182 112 184M30 58Q36 70 34 84M170 58Q164 70 166 84"/></g>' +
  '<path d="M48 189Q100 203 152 189" fill="none" stroke="#fff" stroke-opacity=".45" ' +
  'stroke-width="2" stroke-dasharray="5 4"/>';
const shade = (isBig) =>
  '<g mask="url(#collar)">' +
  inside(
    '<rect x="48" width="104" height="214" fill="url(#g)"/>' +
    '<path d="M0 60 50 84V20L20 40ZM200 60 150 84V20L180 40Z" fill="#000" fill-opacity=".1"/>' +
    (isBig ? details : ''),
  ) +
  '<path d="M60 23 48 84M140 23 152 84" fill="none" stroke="#000" stroke-opacity=".22" ' +
  `stroke-width="3"/></g><g fill="none" stroke="${line}" stroke-linejoin="round">` +
  `<path d="${collar}" stroke-width="3"/>` +
  `<path d="${outline}" stroke-width="${isBig ? 4 : 7}"/></g>`;

const drawing = (content) =>
  '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 214"><defs>' +
  `<clipPath id="c"><path d="${outline}"/></clipPath>` +
  '<linearGradient id="g"><stop offset="0" stop-color="#000" stop-opacity=".26"/>' +
  '<stop offset=".3" stop-color="#fff" stop-opacity=".12"/>' +
  '<stop offset=".62" stop-color="#fff" stop-opacity="0"/>' +
  '<stop offset="1" stop-color="#000" stop-opacity=".3"/></linearGradient>' +
  ['body', 'cuffs', 'collar'].map((id) =>
    `<mask id="${id}" maskUnits="userSpaceOnUse" x="0" y="0" width="200" height="214">` +
    '<rect width="200" height="214" fill="#fff"/>' +
    `<path d="${{ body: sleeves + cuffs, cuffs, collar }[id]}"/></mask>`).join('') +
  `</defs>${content}</svg>`;

const parts = {
  body: () => `<path d="${outline}" fill="#fff"/>`,
  sleeves: () =>
    inside(`<path d="${sleeves}" fill="#fff" mask="url(#cuffs)"/>`) +
    `<path d="${collar}" fill="#fff"/>`,
  shade,
  ...Object.fromEntries(Object.entries(patterns).map(([name, content]) =>
    [name, () => inside(`<g fill="#fff" mask="url(#body)">${content}</g>`)])),
};

mkdirSync(folder, { recursive: true });
const browser = await chromium.launch();
const page = await browser.newPage();
for (const [name, part] of Object.entries(parts)) {
  for (const isBig of [true, false]) {
    // As large as the ready shirts.
    const width = isBig ? 450 : 200;
    const picture = await page.evaluate(
      async ({ source, width, height }) => {
        const canvas = Object.assign(document.createElement('canvas'), { width, height });
        const image = new Image();
        image.width = width;
        image.height = height;
        image.src = `data:image/svg+xml;base64,${source}`;
        await image.decode();
        canvas.getContext('2d').drawImage(image, 0, 0, width, height);
        return canvas.toDataURL('image/webp', 0.92).split(',')[1];
      },
      {
        source: Buffer.from(drawing(part(isBig))).toString('base64'),
        width,
        height: Math.round((width * 214) / 200),
      },
    );
    writeFileSync(`${folder}${name}${isBig ? '' : '_small'}.webp`, Buffer.from(picture, 'base64'));
  }
  console.log(name);
}
await browser.close();
