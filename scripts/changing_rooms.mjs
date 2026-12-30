#!/usr/bin/env node
// Draws the background of the changing room of every look,
// app/assets/looks/<look>/room.webp, from scripts/changing_rooms/<look>.svg. Run it
// after one is added or redrawn; it needs Playwright with Chromium.
// See docs/core_logic/changing_room.md
import { readdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const { chromium } = createRequire(import.meta.url)('playwright');
const path = (relative) => fileURLToPath(new URL(relative, import.meta.url));

// Three times the size on a phone.
const size = { width: 390 * 3, height: 330 * 3 };

const browser = await chromium.launch();
const page = await browser.newPage();
for (const file of readdirSync(path('changing_rooms'))) {
  const look = file.replace('.svg', '');
  const picture = await page.evaluate(
    async ({ source, width, height }) => {
      const canvas = Object.assign(document.createElement('canvas'), { width, height });
      const image = new Image();
      image.width = width;
      image.height = height;
      image.src = `data:image/svg+xml;base64,${source}`;
      await image.decode();
      canvas.getContext('2d').drawImage(image, 0, 0, width, height);
      return canvas.toDataURL('image/webp', 0.88).split(',')[1];
    },
    { source: readFileSync(path(`changing_rooms/${file}`), 'base64'), ...size },
  );
  writeFileSync(path(`../app/assets/looks/${look}/room.webp`), Buffer.from(picture, 'base64'));
  console.log(look);
}
await browser.close();
