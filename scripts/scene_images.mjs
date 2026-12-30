#!/usr/bin/env node
// Draws what is behind and on the drawn scenes of every look as images, in
// app/assets/looks/<look>/:
//   pattern.webp      behind a scene, white, from scripts/scene_images/<look>.svg
//   pitch.webp        the pitch of the profile card, repeated to the right
//   goal.webp         the goal on it
//   sign_hanger.webp  the hanger of the sign to the changing room, white
// A browser draws the whole page again in each frame of a scroll, and an old phone is
// too slow to do that with paths. Run it after a change here; it needs Playwright with
// Chromium. See docs/architect/style_guide.md
import { readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const { chromium } = createRequire(import.meta.url)('playwright');
const path = (relative) => fileURLToPath(new URL(relative, import.meta.url));

// The images are three times as large as on the screen.
const scale = 3;

const svg = (x, y, width, height, content) => ({
  width: width * scale,
  height: height * scale,
  source:
    `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${x} ${y} ${width} ${height}" ` +
    `width="${width * scale}" height="${height * scale}">${content}</svg>`,
});
const rect = (x, y, width, height, fill) =>
  `<rect x="${x}" y="${y}" width="${width}" height="${height}" fill="${fill}"/>`;
const shape = (d, attributes) => `<path d="${d}" ${attributes}/>`;
const line = (color, width) =>
  `fill="none" stroke="${color}" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round"`;
/** Every multiple of `step` from `from` until `to`. */
const steps = (from, to, step) =>
  Array.from({ length: Math.ceil((to - from) / step) }, (_, i) => from + i * step);

// As high as the pitch gets with large text. Only what is at its top differs from
// place to place, so that it can be cut anywhere. It has to continue at its right edge.
const pitchHeight = 120;
const shade = '#00000040';

/** Blades from `top` down, every third one tall. */
const blades = (width, top) =>
  `M-36 200V${top}` +
  steps(-36, width + 36, 12)
    .map((x, i) => `L${x + 6} ${top - (i % 3 ? 9 : 5)}L${x + 12} ${top}`)
    .join('') +
  'V200Z';

const pitches = {
  // Cut out with a white edge.
  stickers: [576, (width) =>
    shape(blades(width, 11), line('#fff', 6)) +
    shape(blades(width, 13), 'fill="#1F7F42"') +
    steps(48, width, 96).map((x) => rect(x, 14, 48, 200, '#1A7039')).join('')],
  // Boards along the line, in front of the crowd.
  stands: [480, (width) =>
    rect(0, 14, width, 200, '#1D6E52') +
    steps(-40, width + 80, 80)
      .map((x) => shape(`M${x} 14H${x + 40}L${x + 4.67} 120H${x - 35.33}Z`, 'fill="#185F47"'))
      .join('') +
    steps(0, width, 80)
      .map((x, i) => {
        const [color, a, b, c, d] = i % 2
          ? ['#FF7D5E', 18, 10, 34, 28]
          : ['#FFE6A8', 14, 22, 42, 10];
        return rect(x, 0, 80, 14, color) + rect(x, 0, 2, 14, '#0E2A33') +
          rect(x + a, 5, b, 4, '#0E2A33') + rect(x + c, 5, d, 4, '#0E2A33');
      })
      .join('') +
    rect(0, 14, width, 4, shade)],
  // The wooden edge of the table, then the felt.
  buttons: [480, (width) =>
    rect(0, 13, width, 200, '#0F4A26') +
    steps(60, width, 120).map((x) => rect(x, 13, 60, 200, '#FFFFFF0C')).join('') +
    rect(0, 1, width, 12, '#8A4B1F') +
    rect(0, 1, width, 3, '#B8743C') +
    shape(
      'M-120 8' + steps(-120, width + 120, 120)
        .map((x) => `Q${x + 30} 5 ${x + 60} 8Q${x + 90} 11 ${x + 120} 8`).join(''),
      line('#5A2C0C80', 1.5),
    ) +
    rect(0, 13, width, 5, shade)],
  comic: [480, (width) => {
    const grass =
      'M-48 200' + steps(-48, width + 48, 24)
        .map((x) => `L${x} 12L${x + 6} 3L${x + 10} 11L${x + 17} 2`).join('') +
      `L${width + 48} 200Z`;
    const dots = [[6, 46, 1.6], [-6, 54, 2.4], [6, 62, 3.2], [-6, 70, 4],
      ...steps(78, 140, 8).map((y, i) => [i % 2 ? -6 : 6, y, 4])];
    return shape(grass, 'fill="#1C7A43"') + shape(grass, line('#111', 4)) +
      steps(0, width + 24, 24).flatMap((x) => dots.map(([dx, y, r]) =>
        `<circle cx="${x + 12 + dx}" cy="${y}" r="${r}" fill="#12602F"/>`)).join('');
  }],
  arcade: [480, (width) =>
    rect(0, 12, width, 200, '#120C2C') +
    steps(0, width, 48).map((x) =>
      rect(x, 43, 48, 2, '#2B1A78') +
      rect(x, 44, 2, 200, '#2B1A78') +
      rect(x + 23, 44, 2, 200, '#2B1A78') +
      [4, 8, 12, 4, 8, 12]
        .map((top, i) => rect(x + i * 8, top, 8, 20 - top, '#5CF2A0')).join('') +
      rect(x, 20, 8, 4, '#0B8F5C') +
      rect(x + 16, 16, 12, 4, '#0B8F5C') +
      rect(x + 36, 20, 8, 4, '#0B8F5C')).join('')],
  calm: [120, (width) =>
    rect(0, 12, width, 200, '#5C1230') + rect(0, 11, width, 1.5, '#E3C27E')],
};

// Seen from its side, open towards the ball that comes from the left.
const goal = (color, width, net, isOutlined = false) => {
  const side = 'M17 12H35L55 57H17Z';
  const top = 'M17 12 7 4H24L35 12Z';
  const frame = 'M7 45V4L17 12V57';
  return shape(side + top, 'fill="#FFFFFF21"') +
    shape(side, line(`${net}B3`, 1.5)) +
    shape(top, line(`${net}B3`, 1.5)) +
    ['M22 12 27 57', 'M28 12 38 57', 'M17 23H40', 'M17 34H45', 'M17 46H50', 'M12 8H30']
      .map((d) => shape(d, line(`${net}8C`, 1.2))).join('') +
    (isOutlined
      ? shape(side, line('#111', 9)) + shape(frame, line('#111', 9)) +
        shape(side, line('#fff', 3))
      : '') +
    shape(frame, line(color, width));
};
const pixelGoal = () => {
  const pixel = 60 / 14;
  return '<g shape-rendering="crispEdges">' + steps(0, 14, 1).flatMap((y) => {
    const last = y < 2 ? 9 : 9 + Math.floor(y / 3);
    return steps(0, last + 1, 1).map((x) => {
      const isPost = y === 0 || x === 0 || x === last;
      if (!isPost && (x + y) % 2) return '';
      return rect(x * pixel, y * pixel, pixel, pixel, isPost ? '#fff' : '#6FE3F5');
    });
  }).join('') + '</g>';
};
const goals = {
  stickers: goal('#FFFFFF', 4.5, '#FFFFFF'),
  stands: goal('#FFE6A8', 4, '#FFE6A8'),
  buttons: goal('#E6B93C', 4.5, '#FFFFFF'),
  comic: goal('#FFFFFF', 4, '#FFFFFF', true),
  arcade: pixelGoal(),
  calm: goal('#E3C27E', 2.2, '#E3C27E'),
};

// On a hanger 150 wide.
const wires = { stickers: 6.5, stands: 9.1, buttons: 6.5, comic: 9.1, arcade: 6.5, calm: 4.55 };
const hanger = (look) =>
  shape(
    'M66 10Q66 3 74 3C84 3 86 14 75 17V24M18 50 75 24 132 50',
    look === 'arcade'
      ? `fill="none" stroke="#fff" stroke-width="${wires[look]}" stroke-linecap="square"`
      : line('#fff', wires[look]),
  );

const browser = await chromium.launch();
const page = await browser.newPage();
const draw = async (file, { source, width, height }, quality) => {
  const picture = await page.evaluate(
    async ({ source, width, height, quality }) => {
      const canvas = Object.assign(document.createElement('canvas'), { width, height });
      const image = new Image();
      image.width = width;
      image.height = height;
      image.src = `data:image/svg+xml;base64,${source}`;
      await image.decode();
      canvas.getContext('2d').drawImage(image, 0, 0, width, height);
      return canvas.toDataURL('image/webp', quality).split(',')[1];
    },
    { source: Buffer.from(source).toString('base64'), width, height, quality },
  );
  writeFileSync(path(`../app/assets/looks/${file}.webp`), Buffer.from(picture, 'base64'));
};
for (const [look, [width, pitch]] of Object.entries(pitches)) {
  await draw(
    `${look}/pattern`,
    { source: readFileSync(path(`scene_images/${look}.svg`)), width: 900, height: 900 },
    0.9,
  );
  await draw(`${look}/pitch`, svg(0, 0, width, pitchHeight, pitch(width)), 0.92);
  // With a margin for the outline.
  await draw(`${look}/goal`, svg(-3, -3, 66, 66, goals[look]), 0.95);
  await draw(`${look}/sign_hanger`, svg(0, 0, 150, 56, hanger(look)), 0.95);
  console.log(look);
}
await browser.close();
