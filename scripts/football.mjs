#!/usr/bin/env node
// Draws the football of every look, in app/assets/looks/<look>/play/:
//   ball.svg     the ball alone
//   middle.svg   the ball between two players, but in the comic book, which has a star there
// It is a real one: twelve patches and the seams between them, seen on a turned sphere.
// `football()` gives the same ball for another picture. Run it after a change here:
//   node scripts/football.mjs
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const styles = {
  stickers: { dark: '#14204a', edge: 2.4 },
  stands: { dark: '#0e2a33', edge: 2, shade: '#b7cfd2' },
  buttons: { dark: '#3b1d09', edge: 2, shade: '#dcc9ae' },
  comic: { dark: '#111', edge: 4, seam: 2.2, seamOpacity: 1 },
  calm: { dark: '#7a1b3d', outline: '#e3c27e', edge: 2.2, flat: '#fbf3e2', seam: 1.2 },
};
/** The places of the ball between two players: the same as of the figures beside it. */
const middles = { stickers: [64, 94], stands: [64, 94], buttons: [64, 94], arcade: [64, 94], calm: [64, 55] };

const unit = (v) => {
  const length = Math.hypot(...v);
  return v.map((x) => x / length);
};
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const between = (a, b, t) => unit(a.map((x, i) => x + (b[i] - x) * t));

// The middles of the patches are the corners of an icosahedron.
const golden = (1 + Math.sqrt(5)) / 2;
const patches = [-1, 1].flatMap((a) => [-golden, golden].flatMap((b) => [[0, a, b], [a, b, 0], [b, 0, a]])).map(unit);
/** The five patches beside each one, in a circle. */
const beside = patches.map((patch) => {
  const side = unit(cross(patch, Math.abs(patch[2]) < 0.9 ? [0, 0, 1] : [1, 0, 0]));
  const up = cross(patch, side);
  const angle = (other) => Math.atan2(dot(other, up), dot(other, side));
  return patches.filter((other) => other !== patch && dot(patch, other) > 0.4).sort((a, b) => angle(a) - angle(b));
});

const turned = ([ax, ay, az]) => ([x, y, z]) => {
  [y, z] = [y * Math.cos(ax) - z * Math.sin(ax), y * Math.sin(ax) + z * Math.cos(ax)];
  [x, z] = [x * Math.cos(ay) + z * Math.sin(ay), z * Math.cos(ay) - x * Math.sin(ay)];
  return [x * Math.cos(az) - y * Math.sin(az), x * Math.sin(az) + y * Math.cos(az), z];
};

/** The parts of a ball with a radius of 17.5 around (20, 20). */
export const football = ({ dark, outline = dark, edge, shade = '#b9c6e2', flat, seam = 1.5, seamOpacity = 0.75 }, turn = [0.42, -0.3, 0.2]) => {
  const radius = 17.5;
  const rotate = turned(turn);
  const place = ([x, y, z]) => {
    const beyond = z < 0 ? Math.hypot(x, y) : 1; // what is behind ends at the edge
    return `${(20 + (x / beyond) * radius).toFixed(1)} ${(20 + (y / beyond) * radius).toFixed(1)}`;
  };
  let fields = '';
  let seams = '';
  patches.forEach((patch, i) => {
    const corners = beside[i].map((other) => between(patch, other, 0.36));
    const points = corners.flatMap((corner, k) => [0, 0.5].map((t) => rotate(between(corner, corners[(k + 1) % 5], t))));
    if (rotate(patch)[2] > -0.42 && points.some((point) => point[2] > 0.02)) fields += `M${points.map(place).join('L')}z`;
    for (const other of beside[i]) {
      if (patches.indexOf(other) < i) continue;
      const [from, to] = [0.34, 0.66].map((t) => rotate(between(patch, other, t)));
      if (from[2] > 0.05 && to[2] > 0.05) seams += `M${place(from)}L${place(to)}`;
    }
  });
  const light = flat
    ? ''
    : `<defs><radialGradient id="ball" cx=".36" cy=".3" r=".78"><stop offset=".45" stop-color="#fff"/><stop offset="1" stop-color="${shade}"/></radialGradient></defs>`;
  return (
    `${light}<circle cx="20" cy="20" r="${radius}" fill="${flat ?? 'url(#ball)'}"/>` +
    `<path d="${seams}" fill="none" stroke="${dark}" stroke-width="${seam}" stroke-linecap="round" stroke-opacity="${seamOpacity}"/>` +
    `<path d="${fields}" fill="${dark}" stroke="${dark}" stroke-width=".8" stroke-linejoin="round"/>` +
    `<circle cx="20" cy="20" r="${radius}" fill="none" stroke="${outline}" stroke-width="${edge}"/>`
  );
};

const pixels = [
  '....eeee....', '..eewwwwee..', '.ewwwkkwwwe.', '.ewwkkkkwwe.', 'ekwwkkkkwwke', 'ekkwwkkwwkke',
  'ekkwwwwwwkke', 'ewwwwwwwwwge', '.ewkkwwkkge.', '.ewkkwwkkge.', '..eeggggee..', '....eeee....',
];
/** The ball of the arcade, 36 wide. */
const pixelBall = Object.entries({ e: '#6f61c0', w: '#fff', g: '#a99fe0', k: '#120c2c' })
  .map(([key, color]) => {
    const runs = pixels.flatMap((row, y) => [...row.matchAll(new RegExp(`${key}+`, 'g'))].map((run) => `M${run.index * 3} ${y * 3}h${run[0].length * 3}v3H${run.index * 3}z`));
    return `<path fill="${color}" d="${runs.join('')}"/>`;
  })
  .join('');

/** The ball of a look. The pixels of the arcade do not turn. */
export const ballOf = (look, turn) => (look === 'arcade' ? pixelBall : football(styles[look], turn));

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const save = (look, name, box, content) =>
    writeFileSync(
      fileURLToPath(new URL(`../app/assets/looks/${look}/play/${name}.svg`, import.meta.url)),
      `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${box}">${content}</svg>\n`,
    );
  for (const look of [...Object.keys(styles), 'arcade']) {
    const ball = ballOf(look);
    save(look, 'ball', look === 'arcade' ? '0 0 36 36' : '0 0 40 40', ball);
    if (!middles[look]) continue;
    const [x, y] = middles[look];
    save(look, 'middle', '0 0 164 136', `<g transform="translate(${x} ${y})${look === 'arcade' ? '' : ' scale(.9)'}">${ball}</g>`);
  }
}
