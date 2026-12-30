#!/usr/bin/env node
// Draws the ready shirts, app/assets/shirts/<name>.webp, from the SVG files in
// scripts/ready_shirts. The _small ones are for where a shirt is a small picture. Run
// it after one is added or redrawn; it needs Playwright with Chromium.
// See docs/core_logic/shirts.md
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const { chromium } = createRequire(import.meta.url)('playwright');
const path = (relative) => fileURLToPath(new URL(relative, import.meta.url));

mkdirSync(path('../app/assets/shirts'), { recursive: true });
const browser = await chromium.launch();
const page = await browser.newPage();
for (const file of readdirSync(path('ready_shirts'))) {
  const name = file.replace('.svg', '');
  // Three times the size on the page.
  const width = name.endsWith('_small') ? 200 : 450;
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
      source: readFileSync(path(`ready_shirts/${file}`), 'base64'),
      width,
      height: Math.round((width * 214) / 200),
    },
  );
  writeFileSync(path(`../app/assets/shirts/${name}.webp`), Buffer.from(picture, 'base64'));
  console.log(name);
}
await browser.close();
