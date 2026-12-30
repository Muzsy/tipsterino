#!/usr/bin/env node
// Draws the small picture of every gift, app/assets/gifts/small/<name>.webp, from
// its SVG files. Run it after a gift is added or redrawn; it needs Playwright with
// Chromium. See docs/core_logic/gifts.md
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const { chromium } = createRequire(import.meta.url)('playwright');
const folder = fileURLToPath(new URL('../app/assets/gifts/', import.meta.url));
const drawings = readdirSync(folder).filter((name) => name.endsWith('.svg'));

// Four times the size on the page, for the densest screens.
const AVATAR = { width: 72 * 4, height: 72 * 4 };
const SCENE = { width: 96 * 4, height: 57 * 4 };

// A scene has a background, and its moving parts over it in the order of names.
const gifts = drawings
  .filter((name) => !name.includes('_'))
  .map((name) => ({ name: name.slice(0, -4), layers: [name], ...AVATAR }));
for (const back of drawings.filter((name) => name.endsWith('_back.svg'))) {
  const name = back.replace('_back.svg', '');
  const parts = drawings.filter((other) => other.startsWith(`${name}_`) && other !== back);
  gifts.push({ name, layers: [back, ...parts.sort()], ...SCENE });
}

mkdirSync(`${folder}small`, { recursive: true });
const browser = await chromium.launch();
const page = await browser.newPage();
for (const { name, layers, width, height } of gifts) {
  const picture = await page.evaluate(
    async ({ sources, width, height }) => {
      const canvas = Object.assign(document.createElement('canvas'), { width, height });
      const context = canvas.getContext('2d');
      context.beginPath();
      context.roundRect(0, 0, width, height, width === height ? width / 2 : width / 16);
      context.clip();
      for (const source of sources) {
        const image = new Image();
        image.src = `data:image/svg+xml;base64,${source}`;
        await image.decode();
        context.drawImage(image, 0, 0, width, height);
      }
      return canvas.toDataURL('image/webp', 0.92).split(',')[1];
    },
    {
      sources: layers.map((layer) => readFileSync(folder + layer, 'base64')),
      width,
      height,
    },
  );
  writeFileSync(`${folder}small/${name}.webp`, Buffer.from(picture, 'base64'));
  console.log(name, layers.join(' '));
}
await browser.close();
