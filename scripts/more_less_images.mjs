#!/usr/bin/env node
// Draws the quiz of piles of every look, in app/assets/looks/<look>/more_less/:
//   scene.webp                 the ground, 390 by 400
//   back.svg, front.svg        what holds a pile, behind and before its pieces, 142 by 220
//   goal_0.svg to goal_3.svg   a piece for each goal: a ball in four positions, or a fan
//   won, points, drawn, lost   a piece for each of those, but where goal_0 stands for all
//   <avatar>_<pose>.webp       the player between the piles, 120 by 150
//   band.svg                   the armband of the captain
// The app puts the colours of the club in place of #0a0b0c (main) and #0d0e0f (second).
// The avatars are those of the penalty duel; a player who is a round piece has only
// `idle`. Run it after a change here or in an avatar; it needs Playwright with Chromium.
// See docs/core_logic/more_less.md
import { mkdirSync, writeFileSync } from 'node:fs';

import { ballOf } from './football.mjs';
import { avatars, coin, cut, ground, inn, looks, openPainter, path, robot, robotColors, shirts, wrap } from './penalty_images.mjs';

const MAIN = '#0a0b0c';
const SECOND = '#0d0e0f';
const small = (box, content) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${box}">${content}</svg>\n`;

/** Rows of letters as pixels, each three wide. */
const pixels = (rows, colors) =>
  Object.entries(colors)
    .map(([key, color]) => {
      const runs = rows.flatMap((row, y) => [...row.matchAll(new RegExp(`${key}+`, 'g'))].map((run) => `M${run.index * 3} ${y * 3}h${run[0].length * 3}v3H${run.index * 3}z`));
      return `<path fill="${color}" d="${runs.join('')}"/>`;
    })
    .join('');

const turns = [[0.42, -0.3, 0.2], [-0.5, 0.45, 1.1], [0.95, 0.2, 2.2], [-0.15, -0.8, 3.4]];

const fan = (i) => {
  const skin = ['#f3c9a0', '#c98d5f', '#ffdcb8', '#8d5a3a'][i];
  const [hat, trim] = i % 2 ? [MAIN, SECOND] : [SECOND, MAIN];
  return `<path d="M3 40q0-13 17-13t17 13z" fill="${MAIN}" stroke="#0e2a33" stroke-width="1.5"/><circle cx="20" cy="19" r="11" fill="${skin}"/><path d="M8.5 16q0-12 11.5-12t11.5 12z" fill="${hat}"/><rect x="7.5" y="13" width="25" height="5" rx="2.5" fill="${trim}"/><circle cx="20" cy="4" r="3.6" fill="${trim}"/><circle cx="16" cy="21" r="1.5" fill="#14204a"/><circle cx="24" cy="21" r="1.5" fill="#14204a"/><path d="M16 25q4 3.5 8 0" fill="none" stroke="#14204a" stroke-width="1.6" stroke-linecap="round"/>`;
};

/** A small cup that stands on the one below. */
const cup = (look) => {
  const outline = look === 'comic' ? '#111' : look === 'calm' ? '#e3c27e' : '#14204a';
  const width = look === 'comic' ? 3.4 : look === 'calm' ? 1.6 : 2.2;
  const gold = look === 'calm' ? '#fbf3e2' : '#ffc21f';
  const dark = look === 'calm' ? '#e3c27e' : '#e59500';
  const base = look === 'calm' ? '#7a1b3d' : look === 'comic' ? '#6a2bc2' : '#1f3fd1';
  const handles = 'M11 9H5q-1 11 9 12M29 9h6q1 11-9 12';
  return `<path d="${handles}" fill="none" stroke="${outline}" stroke-width="${3.2 + width * 1.7}" stroke-linecap="round"/><path d="${handles}" fill="none" stroke="${gold}" stroke-width="3.2" stroke-linecap="round"/><g stroke="${outline}" stroke-width="${width}" stroke-linejoin="round"><path d="M17.5 24h5l1 7h-7z" fill="${dark}"/><path d="M10 4h20q1 21-10 22-11-1-10-22z" fill="${gold}"/></g><path d="M25 5.5h3.700q.3 17-8 19 5-6 4.3-19z" fill="${dark}"/>${look === 'calm' ? '' : '<path d="M14 8q0 7 2.5 11" fill="none" stroke="#fff" stroke-width="2.6" stroke-linecap="round"/>'}<path d="M10 31h20l2 7H8z" fill="${base}" stroke="${outline}" stroke-width="${width}" stroke-linejoin="round"/>`;
};
const pixelCup = pixels(
  ['.kkkkkkkkkk.', 'kykyyyyyokyk', 'kykwyyyyokyk', 'kykwyyyyokyk', 'kykwyyyyokyk', '.kkyyyyyokk.', '...kyyyok...', '....kyok....', '....kyok....', '...kyyook...', '..kbbbbbbk..', '..kkkkkkkk..'],
  { y: '#ffc23d', w: '#fff', k: '#120c2c', o: '#e08a1e', b: '#ff5c7a' },
);

/** A round counter with a sign: a plus for a point, an equals sign for a draw, a cross. */
const counters = {
  points: { fill: '#ffc21f', calm: '#e3c27e', ink: '#14204a', sign: 'M20 12v16M12 20h16' },
  drawn: { fill: '#3f7ee8', calm: '#5a6a86', ink: '#fff', sign: 'M12.5 16h15M12.5 24.500h15' },
  lost: { fill: '#e8453c', calm: '#7a1b3d', ink: '#fff', sign: 'M14 14l12 12M26 14L14 26' },
};
const counter = (look, kind) => {
  const { fill, calm, ink, sign } = counters[kind];
  if (look === 'arcade') {
    const rows = {
      points: ['...kkkkkk...', '.kkccccccKk.'.replace('K', 'k'), '.kccccccccd.', 'kcccciicccdk', 'kcccciicccdk', 'kcciiiiiicdk', 'kcciiiiiicdk', 'kcccciicccdk', 'kcccciicccdk', '.kccccccccd.', '.kkddddddkk.', '...kkkkkk...'],
      drawn: ['...kkkkkk...', '.kkcccccckk.', '.kccccccccd.', 'kccccccccdkk'.slice(0, 11) + 'k', 'kcciiiiiicdk', 'kccccccccddk', 'kccccccccddk', 'kcciiiiiicdk', 'kccccccccddk', '.kccccccccd.', '.kkddddddkk.', '...kkkkkk...'],
      lost: ['...kkkkkk...', '.kkcccccckk.', '.kccccccccd.', 'kcciccccicdk', 'kccciccicddk', 'kcccciicccdk', 'kcccciicccdk', 'kccciccicddk', 'kcciccccicdk', '.kccccccccd.', '.kkddddddkk.', '...kkkkkk...'],
    }[kind];
    const dark = { points: '#e08a1e', drawn: '#2a5ab8', lost: '#b3205a' }[kind];
    return pixels(rows, { k: '#120c2c', c: kind === 'lost' ? '#ff5c7a' : fill, d: dark, i: kind === 'points' ? '#120c2c' : '#fff' });
  }
  const isCalm = look === 'calm';
  const outline = look === 'comic' ? '#111' : isCalm ? '#e3c27e' : '#14204a';
  return `<circle cx="20" cy="20" r="17.5" fill="${isCalm ? calm : fill}" stroke="${outline}" stroke-width="${look === 'comic' ? 4 : 2.4}"/>${isCalm ? '' : '<path d="M8.5 18q1.5-8 9-9.5" fill="none" stroke="#fff" stroke-width="2.6" stroke-linecap="round" opacity=".7"/>'}<path d="${sign}" fill="none" stroke="${isCalm && kind === 'points' ? '#2b0f1a' : ink}" stroke-width="${isCalm ? 3 : 5}" stroke-linecap="round"/>`;
};

/** The parts that hold a pile. */
const cages = (l) => {
  const c = MAIN;
  let b = '', f = '';
  if (l === 'stickers') {
    let net = '';
    // Cut at the sides, so that nothing sticks out.
    for (let i = 0; i < 9; i++) net += `M8 ${i * 28 - 34}L122 ${i * 28 + 32}M122 ${i * 28 - 34}L8 ${i * 28 + 32}`;
    b = `<path d="M8 2V190q0 10 10 10h94q10 0 10-10V2z" fill="#0b1c5e" opacity=".62"/>`;
    f = `<clipPath id="n"><path d="M8 4h114v196H8z"/></clipPath><path clip-path="url(#n)" d="${net}" stroke="#fff" stroke-width="1.5" opacity=".33" fill="none"/><path d="M8 4V190q0 10 10 10h94q10 0 10-10V4" fill="none" stroke="#14204a" stroke-width="10" stroke-linecap="round"/><path d="M8 4V190q0 10 10 10h94q10 0 10-10V4" fill="none" stroke="#fff" stroke-width="5.5" stroke-linecap="round"/><g stroke="#14204a" stroke-width="2.5"><rect x="-1" y="-2" width="18" height="15" rx="6" fill="${c}"/><rect x="113" y="-2" width="18" height="15" rx="6" fill="${c}"/></g>`;
  }
  if (l === 'stands') {
    b = '<path d="M4 2h122v198H4z" fill="#0a2a34"/>';
    for (let i = 0; i < 9; i++) b += `<path d="M4 ${22 + i * 22}h122v3H4z" fill="#17606f"/>`;
    f = `<path d="M4 200V-2M126 200V-2" stroke="#ffd98a" stroke-width="5" stroke-linecap="round"/><path d="M4 186h122M4 200h122" stroke="#ffd98a" stroke-width="4"/><path d="M24 186v14M45 186v14M65 186v14M85 186v14M106 186v14" stroke="#ffd98a" stroke-width="2.5"/><path d="M4 0l22 6-22 9zM126 0l-22 6 22 9z" fill="${c}" stroke="#0e2a33" stroke-width="1.5"/>`;
  }
  if (l === 'buttons') {
    b = '<rect x="-1" y="-1" width="134" height="208" rx="10" opacity=".3"/><rect x="-4" y="-6" width="138" height="210" rx="10" fill="#b06a32"/><path d="M-2 40q60-8 134 2M-2 120q70 8 134-2M-2 -1q70 6 134 0" fill="none" stroke="#8a4b1f" stroke-width="2"/><rect x="5" y="3" width="120" height="193" rx="5" fill="#0f4a28"/><path d="M5 8q0-5 5-5h110q5 0 5 5v5H5z" opacity=".35"/>';
    f = '<g fill="#f0c64a" stroke="#6b3a14"><circle cx="1" cy="-1" r="3"/><circle cx="129" cy="-1" r="3"/><circle cx="1" cy="199" r="3"/><circle cx="129" cy="199" r="3"/></g>';
  }
  if (l === 'comic') {
    b = '<path d="M2-4h126v12l-6 6v172q0 14-14 14H22q-14 0-14-14V14L2 8z" fill="#eafaff" opacity=".78"/><ellipse cx="65" cy="-1" rx="64" ry="9" fill="#111"/><ellipse cx="65" cy="1" rx="56" ry="5" fill="#33405e"/>';
    f = `<path d="M8 14v172q0 14 14 14h86q14 0 14-14V14" fill="none" stroke="#111" stroke-width="5.5"/><path d="M1-1Q65 16 129-1V9Q65 27 1 9z" fill="${c}" stroke="#111" stroke-width="4.5" stroke-linejoin="round"/><path d="M19 30v88M19 130v14" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".9"/>`;
  }
  if (l === 'arcade') {
    b = '<path d="M8 0h114v200H8z" fill="#070314"/>';
    for (let i = 1; i < 10; i++) b += `<path d="M8 ${i * 20}h8M114 ${i * 20}h8" stroke="#6fe3f5" stroke-width="2" opacity=".8"/>`;
    f = `<path d="M4-4h6v202h110V-4h6v208H4z" fill="#6fe3f5"/><path d="M0-8h14v8H0zM116-8h14v8h-14z" fill="${c}"/><path d="M0-8h14v2H0zM116-8h14v2h-14z" fill="#fff" opacity=".6"/>`;
  }
  if (l === 'calm') {
    b = '<rect x="8" y="0" width="114" height="200" rx="16" fill="#000" opacity=".2"/>';
    f = `<path d="M8 0V184q0 16 16 16h82q16 0 16-16V0" fill="none" stroke="#e3c27e" stroke-width="2.5" stroke-linecap="round"/><circle cx="8" cy="-3" r="4" fill="${c}" stroke="#e3c27e" stroke-width="1.5"/><circle cx="122" cy="-3" r="4" fill="${c}" stroke="#e3c27e" stroke-width="1.5"/>`;
  }
  return [b, f];
};

/** The angles of the left arm, the right arm and the head, and how far the body sinks. */
const poses = {
  idle: [0, 0, 0, 0],
  think: [0, -158, 8, 0],
  win: [142, -142, 0, 0],
  lose: [-12, 12, -13, 4],
};
const turn = (angle, x, y, content) => `<g transform="rotate(${angle} ${x} ${y})">${content}</g>`;

/** The player between the piles. The app adds any other head to `neutral`. */
const player = (l, k, pose) => {
  if (l === 'buttons' || l === 'calm') {
    const disc = inn(coin(l, k));
    return wrap(
      '0 0 120 150',
      `<g transform="translate(9 40) scale(1.6)">${l === 'calm' ? `<clipPath id="m"><circle cx="32" cy="32" r="31"/></clipPath><g clip-path="url(#m)">${disc}</g><circle cx="32" cy="32" r="30.5" fill="none" stroke="#e3c27e" stroke-width="2.5"/>` : disc}</g>`,
    );
  }
  const bot = k === 'robot', sq = l === 'arcade';
  // The machine has its head and its body in one, so its hands stay beside them.
  const [left, right, tilt, sink] = bot ? { ...poses, think: [0, -112, 5, 0], win: [112, -112, 0, 0], lose: [-12, 12, -7, 2] }[pose] : poses[pose];
  const c = bot ? robotColors[l][0] : shirts[l][k];
  const d = bot ? robotColors[l][1] : { stickers: '#14204a', stands: '#0e2a33', comic: '#6a2bc2', arcade: '#1c1440' }[l];
  const o = l === 'comic' ? '#111' : l === 'stickers' ? '#14204a' : 'none';
  const w = l === 'comic' ? 3.5 : l === 'stickers' ? 2 : 0;
  const skin = '#f3c9a0';
  const arm = (x, hand) =>
    sq
      ? `<path d="M${x - 6} 82h12v26h-12z" fill="${c}"/><path d="M${x - 7} 104h14v11h-14z" fill="#fff"/>`
      : `<path d="M${x} 86Q${hand} 96 ${hand} 110" fill="none" stroke="${o}" stroke-width="${13 + w * 2}" stroke-linecap="round"/><path d="M${x} 86Q${hand} 96 ${hand} 110" fill="none" stroke="${c}" stroke-width="13" stroke-linecap="round"/><circle cx="${hand}" cy="114" r="8.5" fill="${bot ? d : l === 'stickers' ? '#fff' : skin}" stroke="${o}" stroke-width="${w}"/>`;
  const arms = turn(left, 37, 86, arm(sq ? 28 : 37, sq ? 0 : 25)) + turn(right, 83, 86, arm(sq ? 92 : 83, 95));
  const legs = sq
    ? `<path d="M42 122h12v16H42zM66 122h12v16H66z" fill="${bot ? d : skin}"/><path d="M34 136h20v11H34zM66 136h20v11H66z" fill="#ff5c7a"/>`
    : `<g stroke="${o}" stroke-width="${w}" stroke-linejoin="round"><path d="M43 118h13v20H43zM64 118h13v20H64z" fill="${bot ? d : '#fff'}"/><path d="M43 126h13v5H43zM64 126h13v5H64z" fill="${c}"/><path d="M34 147q-2-11 9-11h14v11zM86 147q2-11-9-11H63v11z" fill="${bot ? c : '#e8453c'}"/></g>`;
  const star = l === 'stickers' ? `<path d="M60 84l3 6 6.5.8-4.8 4.5 1.3 6.5-6-3.3-6 3.3 1.3-6.5-4.8-4.5 6.5-.8z" fill="${k === 'cat' ? '#1f3fd1' : '#fff'}"/>` : '';
  const torso = bot
    ? ''
    : sq
      ? `<path d="M34 78h52v32H34z" fill="${c}"/><path d="M34 108h52v14H66v-6H54v6H34z" fill="${d}"/><path d="M55 86h10v14H55z" fill="#fff"/>`
      : `<g stroke="${o}" stroke-width="${w}" stroke-linejoin="round"><path d="M36 78q24-9 48 0l2 32H34z" fill="${c}"/><path d="M34 108h52l2 16H65l-5-7-5 7H32z" fill="${d}"/></g>${star}`;
  const [x, y, size] = l === 'stickers' ? [14, -3, 92] : sq ? [18, 4, 84] : [22, 16, 76];
  const head = bot
    ? sq
      ? `<g transform="translate(22 14) scale(1.46)">${inn(robot(l))}</g>`
      : `<g transform="translate(14 8) scale(.92 1.02)">${inn(robot(l))}</g>`
    : k === 'neutral'
      ? ''
      : `<g transform="translate(${x} ${y}) scale(${size / 64})">${inn(cut(l, k))}</g>`;
  // The head goes with the body, and a sad one hangs.
  const upper = `<g transform="translate(0 ${sink})">${bot ? '' : arms}${torso}<g transform="translate(0 ${sink * 1.75}) rotate(${tilt} 60 84)">${head}</g>${bot ? arms : ''}</g>`;
  return wrap('0 0 120 150', legs + upper);
};

const band = (l) => {
  const line = l === 'comic' ? '#111' : '#14204a';
  return `<path d="M4 8q28-9 56 0v24q-28 9-56 0z" fill="#ffd02e" stroke="${line}" stroke-width="3" stroke-linejoin="round"/><path d="M38 14q-7-5-12 1-3 5 1 9 5 4 11-1" fill="none" stroke="#14204a" stroke-width="5" stroke-linecap="round"/>`;
};

/** The ground of the penalty duel without its goal and its marks. */
const field = (l) => {
  const before = ground(l).replace(/<g fill="none" stroke="[^"]*" stroke-width="\d" opacity="\.85">[^]*$/, '');
  const line = l === 'arcade' ? '#6fe3f5' : l === 'calm' ? '#e3c27e' : '#fff';
  return `${before}<g fill="none" stroke="${line}" stroke-width="${l === 'calm' ? 2 : 4}" opacity=".7"><path d="M-4 268H394"/><ellipse cx="195" cy="352" rx="92" ry="30"/></g></svg>`;
};

const { draw, close } = await openPainter();
for (const look of looks) {
  mkdirSync(path(`../app/assets/looks/${look}/more_less`), { recursive: true });
  const save = (name, box, content) => writeFileSync(path(`../app/assets/looks/${look}/more_less/${name}.svg`), small(box, content));
  await draw(`${look}/more_less/scene`, field(look), 0.85);
  const [back, front] = cages(look);
  save('back', '-6 -10 142 220', back);
  save('front', '-6 -10 142 220', front);
  save('band', '0 0 64 40', band(look));
  if (look === 'stands') {
    turns.forEach((_, i) => save(`goal_${i}`, '0 0 40 40', fan(i)));
  } else if (look !== 'buttons') {
    const box = look === 'arcade' ? '0 0 36 36' : '0 0 40 40';
    turns.forEach((at, i) => save(`goal_${i}`, box, ballOf(look, at)));
    save('won', box, look === 'arcade' ? pixelCup : cup(look));
    for (const kind of Object.keys(counters)) save(kind, box, counter(look, kind));
  }
  for (const key of [...avatars, 'robot', 'neutral']) {
    const isPiece = look === 'buttons' || look === 'calm';
    // Without a head of its own a round piece is the avatar itself.
    if (isPiece && key === 'neutral') continue;
    for (const pose of isPiece ? ['idle'] : Object.keys(poses)) await draw(`${look}/more_less/${key}_${pose}`, player(look, key, pose), 0.88);
  }
  console.log(look);
}
await close();
