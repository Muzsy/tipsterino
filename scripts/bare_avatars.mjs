#!/usr/bin/env node
// Makes the avatars that wear a hat from the shop out of the ones that have a hat, a
// helmet or high hair of their own: app/assets/**/<name>_bare.svg. Run it after one of
// these avatars is redrawn, and keep `_bare` in
// app/lib/src/features/friends/domain/avatar_head.dart in step.
// See docs/core_logic/shop.md
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const path = (relative) => fileURLToPath(new URL(`../app/assets/${relative}`, import.meta.url));

/** Replaces what is between two texts, both included. */
function cut(source, from, to, put = '') {
  const start = source.indexOf(from);
  const end = source.indexOf(to, start);
  if (start < 0 || end < 0) throw new Error(`Not found: ${from} … ${to}`);
  return source.slice(0, start) + put + source.slice(end + to.length);
}

function bare(file, ...cuts) {
  const source = cuts.reduce((text, args) => cut(text, ...args), readFileSync(path(`${file}.svg`), 'utf8'));
  writeFileSync(path(`${file}_bare.svg`), source);
}

const hair = (color) => `<path d="M16 32q-1-20 16-20t16 20q-4-10-16-10T16 32z" fill="${color}"/>`;
bare('looks/stands/avatars/fox', ['<circle cx="32" cy="7"', 'rx="3.5" fill="#ffd98a"/>', hair('#7a3b1d')]);
bare('looks/stands/avatars/owl', ['<circle cx="32" cy="7"', 'rx="3.5" fill="#d8485a"/>', hair('#c98a2e')]);
bare('looks/stands/avatars/bunny', ['<circle cx="32" cy="7"', 'rx="3.5" fill="#8fd6ea"/>', hair('#231a18')]);
bare('looks/stands/avatars/bear', ['<path d="M17 25q0-15', 'H30z" fill="#ffffff"/>', hair('#3a2418')]);
bare('looks/stands/avatars/cat', ['<path d="M17 25q0-15', 'H30z" fill="#ff7d5e"/>', hair('#5a3020')]);

const comic = (d, color) =>
  `<path d="${d}" fill="${color}" stroke="#111" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round"/>`;
const flat = 'M14 29Q12 11 32 11t18 18z';
bare('looks/comic/avatars/fox', ['<path d="M14 27Q10 10', '/>', comic('M14 30Q11 11 32 11t18 19l-6-6-6 4-6-5-7 5-6-4z', '#ffb02e')]);
bare('looks/comic/avatars/bear', ['<path d="M14 30V18', 'stroke-linecap="round"/><path d="M29 6h6v20h-6z" fill="#ff4b8b" stroke="#111" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round"/>', comic(flat, '#5a3020')]);
bare('looks/comic/avatars/owl', ['<path d="M13 28Q12 8', 'M60 18l-12 2" stroke="#111" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round"/>', comic(flat, '#231a18')]);
bare('looks/comic/avatars/cat', ['<path d="M13 32 12 6', '/>', comic('M13 32Q11 11 32 11t19 21z', '#3a3350')]);

bare('looks/arcade/avatars/bear', ['<path d="M21.5 11h21', '/>']);
// The head under the hat of the wizard is small, so it gets bigger too.
bare(
  'looks/arcade/avatars/bunny',
  ['<path d="M32 11h3.5', '<path d="M28.5 21.5h3.5v3.52h-3.5z" fill="#ffc83d"/>', '<g transform="translate(-10.9 -18.5) scale(1.34)"><path d="M25 28.5h14v3.52h-14zM21.5 32h21v3.52h-21z" fill="#ffffff"/><path d="M25 32h14v3.52h-14z" fill="#f2c29b"/>'],
  ['</svg>', '</svg>', '</g></svg>'],
);

bare('gifts/polar', ['<path d="M58 72C60 22', 'stroke="#c4d5ea" stroke-width="5" stroke-linecap="round"/>']);
bare('gifts/lion', ['<path d="M74 60 66 14', '<circle cx="174" cy="14" r="5"/></g>']);
bare('gifts/tiger', ['<path d="M46 82Q120 44', 'stroke="#e23b4a" stroke-width="4"/>']);
