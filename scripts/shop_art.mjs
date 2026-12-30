#!/usr/bin/env node
// Draws the hats, the challenge cards and the scenes of the celebrations,
// app/assets/shop/*/<name>.webp, from the SVG files in scripts/shop_art. Run it after
// one is added or redrawn; it needs Playwright with Chromium.
// See docs/core_logic/shop.md
import { mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const { chromium } = createRequire(import.meta.url)('playwright');
const path = (relative) => fileURLToPath(new URL(relative, import.meta.url));

// How many pixels a unit of the drawing gets. The _small ones are for where there are
// many on a page. A scene has a whole picture too, for where it stands still.
const SIZES = {
  hats: () => ({ '': 3, _small: 1.2 }),
  cards: () => ({ '': 3, _small: 1.5 }),
  scenes: (name) => ({ '': name.includes('_') ? 2.5 : 1.5 }),
};

const browser = await chromium.launch();
const page = await browser.newPage();
for (const [folder, sizes] of Object.entries(SIZES)) {
  const target = path(`../app/assets/shop/${folder}`);
  rmSync(target, { recursive: true, force: true });
  mkdirSync(target, { recursive: true });
  for (const file of readdirSync(path(`shop_art/${folder}`))) {
    const name = file.replace('.svg', '');
    const source = readFileSync(path(`shop_art/${folder}/${file}`), 'utf8');
    const [width, height] = source.match(/viewBox="\S+ \S+ (\S+) (\S+)"/).slice(1).map(Number);
    for (const [suffix, scale] of Object.entries(sizes(name))) {
      const picture = await page.evaluate(
        async ({ source, width, height }) => {
          const canvas = Object.assign(document.createElement('canvas'), { width, height });
          const image = new Image();
          image.width = width;
          image.height = height;
          image.src = `data:image/svg+xml;charset=utf-8,${encodeURIComponent(source)}`;
          await image.decode();
          canvas.getContext('2d').drawImage(image, 0, 0, width, height);
          return canvas.toDataURL('image/webp', 0.9).split(',')[1];
        },
        { source, width: Math.round(width * scale), height: Math.round(height * scale) },
      );
      writeFileSync(`${target}/${name}${suffix}.webp`, Buffer.from(picture, 'base64'));
    }
  }
  console.log(folder);
}
await browser.close();
