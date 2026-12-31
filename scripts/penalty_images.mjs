#!/usr/bin/env node
// Draws the penalty duel of every look as images, in app/assets/looks/<look>/penalty/:
//   scene.webp            the goal and the pitch, 390 by 400
//   goal.webp             the goal alone, for the poster, 200 by 104
//   <avatar>_ready.webp   the player as a goalkeeper, 120 by 144
//   <avatar>_up.webp      the same with both hands over the head
//   <avatar>_dive.webp   stretched out to the left, 170 by 120
//   <avatar>_foot.webp    what kicks the ball, 130 by 150
// The avatars are those with a drawing, `robot`, and `neutral`: a player without a head,
// on which the app puts any other avatar. Run it after a change here or in an avatar; it
// needs Playwright with Chromium. See docs/core_logic/penalty_duels.md
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const { chromium } = createRequire(import.meta.url)('playwright');
export const path = (relative) => fileURLToPath(new URL(relative, import.meta.url));
export const looks = ['stickers', 'stands', 'buttons', 'comic', 'arcade', 'calm'];
export const avatars = ['fox', 'bear', 'owl', 'frog', 'bunny', 'cat'];
const read = (relative) => readFileSync(path(relative), 'utf8').trim();

/** The shirts, close to the colours of the avatar. */
export const shirts = {
  stickers: { fox: '#ffd02e', owl: '#d2301b', bear: '#17a06a', cat: '#fff', frog: '#8a4fd0', bunny: '#2aa7c9', neutral: '#8c97a8' },
  stands: { fox: '#ff7d5e', owl: '#ffd98a', bear: '#8fd6ea', cat: '#cdb8ff', frog: '#7fd0a0', bunny: '#e79ac4', neutral: '#c9d3d6' },
  comic: { fox: '#ff6a2b', owl: '#ffe94a', bear: '#8c97a8', cat: '#3d3354', frog: '#4fc46a', bunny: '#ff4b8b', neutral: '#8fd9ff' },
  arcade: { fox: '#4a2bd6', owl: '#ff5c7a', bear: '#0b9b8f', cat: '#ffc23d', frog: '#b3205a', bunny: '#8d6bff', neutral: '#b9b0e8' },
};
export const robotColors = { stickers: ['#8fb0ff', '#1f3fd1'], stands: ['#8fd6ea', '#17606f'], comic: ['#4fe0c0', '#6a2bc2'], arcade: ['#6fe3f5', '#ff7ac0'] };

export const inn = (source) => source.replace(/<metadata[^]*?<\/metadata>/g, '').replace(/^[^]*?<svg[^>]*>/, '').replace(/<\/svg>\s*$/, '');
export const wrap = (box, content) => {
  const [, , width, height] = box.split(' ');
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${box}" width="${width * 3}" height="${height * 3}">${content}</svg>`;
};
const steps = (from, to) => Array.from({ length: to - from }, (_, i) => from + i);
const pattern = (look) => inn(read(`scene_images/${look}.svg`));
export const robot = (look) => read(`../app/assets/looks/${look}/play/robot.svg`);
const avatar = (look, key) => read(`../app/assets/looks/${look}/avatars/${key}.svg`);
/** An avatar without its ground, in the comic book the dots too. */
export const cut = (look, key) => {
  const figure = avatar(look, key).replace(/<rect width="64" height="64"[^>]*\/>/, '');
  return look === 'comic' ? figure.replace(/<path [^>]*\/>/, '') : figure;
};
/** The button or the medal that plays itself. */
export const coin = (look, key) =>
  key === 'robot' ? robot(look) : look === 'buttons' ? cut(look, key) : avatar(look, key);

const keeper=(l,k,up)=>{
 const ln=(p,c,w,o)=>(o?`<path d="${p}" stroke="${o}" stroke-width="${w+7}"/>`:'')+`<path d="${p}" stroke="${c}" stroke-width="${w}"/>`;
 const arms=up?['M36 80Q22 52 28 22','M84 80Q98 52 92 22']:['M36 80Q16 92 14 66','M84 80Q104 92 106 66'],gl=up?[[27,14],[93,14]]:[[14,56],[106,56]];
 if(l==='buttons'){const g=up?[[34,16],[86,16]]:[[14,76],[106,76]];return wrap('0 0 120 144',`${k==='neutral'?'':`<g transform="translate(6 30) scale(1.69)">${inn(coin(l,k))}</g>`}${g.map(([x,y])=>`<circle cx="${x+1}" cy="${y+3}" r="12" opacity=".3"/><circle cx="${x}" cy="${y}" r="12" fill="#fff" stroke="#c9b68a" stroke-width="2"/><circle cx="${x}" cy="${y}" r="5.500" fill="#d9a92f"/>`).join('')}`)}
 if(l==='calm')return wrap('0 0 120 144',`<g fill="none" stroke="#e3c27e" stroke-width="4" stroke-linecap="round">${arms.map(d=>`<path d="${d}"/>`).join('')}<path d="M48 104L42 138H34M72 104L78 138H86"/></g>${gl.map(([x,y])=>`<circle cx="${x}" cy="${y}" r="9" fill="#7a1b3d" stroke="#e3c27e" stroke-width="3.500"/>`).join('')}${k==='neutral'?'':`<clipPath id="c"><circle cx="32" cy="32" r="32"/></clipPath><g transform="translate(22 33) scale(1.190)"><g clip-path="url(#c)">${inn(coin(l,k))}</g><circle cx="32" cy="32" r="31" fill="none" stroke="#e3c27e" stroke-width="2.500"/></g>`}`);
 const bot=k==='robot',c=bot?robotColors[l][0]:shirts[l][k],d=bot?robotColors[l][1]:l==='stickers'?'#14204a':l==='stands'?'#0e2a33':l==='comic'?'#6a2bc2':'#1c1440',o=l==='comic'?'#111':0,sq=l==='arcade';
 const g0=`<g fill="none" stroke-linecap="${sq?'butt':'round'}" stroke-linejoin="${sq?'miter':'round'}" ${sq?'shape-rendering="crispEdges"':''}>`;
 const P=sq?(up?['M37 84V24','M83 84V24']:['M37 80H12V62','M83 80H108V62']):arms;
 const legs=g0+ln('M49 112V130',bot?d:'#f3c9a0',sq?12:11,o)+ln('M71 112V130',bot?d:'#f3c9a0',sq?12:11,o)+'</g>'+`<g fill="${bot?c:'#e8453c'}" ${o?`stroke="${o}" stroke-width="3"`:''}><path d="M36 128h20v12H32q-2-9 4-12zM64 128h20q6 3 4 12H64z"/></g>`;
 const arm=g0+P.map(p=>ln(p,c,sq?13:14,o)).join('')+'</g>';
 const gloves=(sq?(up?[[37,18],[83,18]]:[[12,54],[108,54]]):gl).map(([x,y])=>sq?`<path d="M${x-11} ${y-10}h22v20h-22z" fill="#fff"/><path d="M${x-11} ${y+5}h22v5h-22z" fill="#5cf2a0"/>`:`<g ${o?`stroke="${o}" stroke-width="3"`:'stroke="#14204a" stroke-width="2"'}><circle cx="${x}" cy="${y}" r="12.500" fill="#fff"/></g><circle cx="${x}" cy="${y}" r="5" fill="${bot?d:'#2fb36a'}"/>`).join('');
 const st=o?`stroke="${o}" stroke-width="3.500" stroke-linejoin="round"`:'';
 let top;
 if(bot)top=sq?`<g transform="translate(18 8) scale(1.600)">${inn(robot(l))}</g>`:`<g transform="translate(13 8) scale(.940)">${inn(robot(l))}</g>`;
 else{const torso=sq?`<path d="M32 74h56v32H32z" fill="${c}"/><path d="M32 104h56v14H64v-6h-8v6H32z" fill="${d}"/><path d="M54 82h12v14H54z" fill="#fff"/>`:`<path d="M34 72q26-10 52 0l2 34H32z" fill="${c}" ${st}/><path d="M32 103h56l2 17H65l-5-8-5 8H30z" fill="${d}" ${st}/>`;
  const h=k==='neutral'?'':l==='stickers'?`<g transform="translate(15 -5) scale(1.400)">${inn(cut(l, k))}</g>`:sq?`<g transform="translate(18 0) scale(1.310)">${inn(cut(l, k))}</g>`:`<g transform="translate(22 14) scale(1.190)">${inn(cut(l, k))}</g>`;
  top=torso+(l==='stickers'?`<path d="M60 80l3 6 6.500.8-4.800 4.500 1.300 6.500-6-3.300-6 3.300 1.300-6.500-4.800-4.500 6.500-.8z" fill="${k==='cat'?'#1f3fd1':'#fff'}"/>`:'')+h}
 return wrap('0 0 120 144',legs+(up?arm+gloves+top:top+arm+gloves));
};

// Stretched out to the left. The body lies, the head stays nearly upright. In the arcade
// everything turns by right angles, so that the pixels stay on their grid.
const diver = (l, k) => {
  const bot = k === 'robot', sq = l === 'arcade', o = l === 'comic' ? '#111' : 0;
  if (l === 'buttons') {
    const gloves = [[34, 46], [46, 21]].map(([x, y]) => `<circle cx="${x + 1}" cy="${y + 3}" r="12" opacity=".3"/><circle cx="${x}" cy="${y}" r="12" fill="#fff" stroke="#c9b68a" stroke-width="2"/><circle cx="${x}" cy="${y}" r="5.5" fill="#d9a92f"/>`).join('');
    return wrap('0 0 170 120', (k === 'neutral' ? '' : `<g transform="translate(108 66) rotate(-24) scale(1.55) translate(-32 -32)">${inn(coin(l, k))}</g>`) + gloves);
  }
  const lean = sq ? -90 : -68;
  const body = (content) => wrap('0 0 170 120', `<g transform="translate(106 ${sq ? 62 : 70}) rotate(${lean}) translate(-60 -90)">${content}</g>`);
  const upright = (y, content) => `<g transform="rotate(${sq ? 90 : 46} 60 ${y})">${content}</g>`;
  if (l === 'calm') {
    return body(`<g fill="none" stroke="#e3c27e" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"><path d="M34 74Q34 34 48 8M86 74Q86 34 72 8M48 104L42 138H34M72 104L92 118 86 136"/></g>` +
      [[47, 2], [73, 2]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="9" fill="#7a1b3d" stroke="#e3c27e" stroke-width="3.5"/>`).join('') +
      (k === 'neutral' ? '' : `<clipPath id="c"><circle cx="32" cy="32" r="32"/></clipPath>${upright(71, `<g transform="translate(22 33) scale(1.19)"><g clip-path="url(#c)">${inn(coin(l, k))}</g><circle cx="32" cy="32" r="31" fill="none" stroke="#e3c27e" stroke-width="2.5"/></g>`)}`));
  }
  const c = bot ? robotColors[l][0] : shirts[l][k];
  const d = bot ? robotColors[l][1] : { stickers: '#14204a', stands: '#0e2a33', comic: '#6a2bc2', arcade: '#1c1440' }[l];
  const line = (path, color, width) => (o ? `<path d="${path}" stroke="${o}" stroke-width="${width + 7}"/>` : '') + `<path d="${path}" stroke="${color}" stroke-width="${width}"/>`;
  const strokes = (content) => `<g fill="none" stroke-linecap="${sq ? 'butt' : 'round'}" stroke-linejoin="round">${content}</g>`;
  const outline = o ? `stroke="${o}" stroke-width="3"` : '';
  const leg = strokes(line('M49 110V130', bot ? d : '#f3c9a0', sq ? 12 : 11)) + `<path d="M36 128h20v12H32q-2-9 4-12z" fill="${bot ? c : '#e8453c'}" ${outline}/>`;
  const other = `<g transform="${sq ? 'translate(120 -6) scale(-1 1)' : 'rotate(-30 71 108) translate(120 0) scale(-1 1)'}">${leg}</g>`;
  const arms = strokes((sq ? ['M37 84V6', 'M83 84V6'] : ['M38 82Q30 40 46 8', 'M82 82Q90 40 74 8']).map((path) => line(path, c, sq ? 13 : 14)).join(''));
  const gloves = (sq ? [[37, 2], [83, 2]] : [[46, 0], [74, 0]]).map(([x, y]) => sq
    ? `<path d="M${x - 11} ${y - 10}h22v20h-22z" fill="#fff"/><path d="M${x - 11} ${y + 5}h22v5h-22z" fill="#5cf2a0"/>`
    : `<circle cx="${x}" cy="${y}" r="12.5" fill="#fff" stroke="${o || '#14204a'}" stroke-width="${o ? 3 : 2}"/><circle cx="${x}" cy="${y}" r="5" fill="${bot ? d : '#2fb36a'}"/>`).join('');
  if (bot) return body(leg + other + arms + gloves + `<g transform="${sq ? 'translate(18 8) scale(1.6)' : 'translate(13 8) scale(.94)'}">${inn(robot(l))}</g>`);
  const torso = sq
    ? `<path d="M32 74h56v32H32z" fill="${c}"/><path d="M32 104h56v14H64v-6h-8v6H32z" fill="${d}"/><path d="M54 82h12v14H54z" fill="#fff"/>`
    : `<path d="M34 72q26-10 52 0l2 34H32z" fill="${c}" ${outline}/><path d="M32 103h56l2 17H65l-5-8-5 8H30z" fill="${d}" ${outline}/>`;
  const star = l === 'stickers' ? `<path d="M60 80l3 6 6.5.8-4.8 4.5 1.3 6.5-6-3.3-6 3.3 1.3-6.5-4.8-4.5 6.5-.8z" fill="${k === 'cat' ? '#1f3fd1' : '#fff'}"/>` : '';
  const place = { stickers: 'translate(15 -5) scale(1.4)', arcade: 'translate(18 0) scale(1.31)' }[l] ?? 'translate(22 14) scale(1.19)';
  // Without the shoulders that some avatars have: they belong to the body here.
  const face = k === 'neutral' ? '' : l === 'stands' || l === 'comic' ? `<clipPath id="f"><path d="M0-20h64V46H0z"/></clipPath><g clip-path="url(#f)">${inn(cut(l, k))}</g>` : inn(cut(l, k));
  const head = face && upright(44, `<g transform="${place}">${face}</g>`);
  return body(leg + other + arms + gloves + torso + star + head);
};

// What kicks the ball: a boot, or the button itself.
const boot=(l,k)=>{
 if(l==='buttons'||l==='calm')return wrap('0 0 130 150',l==='calm'?`<clipPath id="c"><circle cx="32" cy="32" r="32"/></clipPath><g transform="translate(16 42) scale(1.450)"><g clip-path="url(#c)">${inn(coin(l,k))}</g><circle cx="32" cy="32" r="31" fill="none" stroke="#e3c27e" stroke-width="2.500"/></g>`:`<g transform="translate(14 40) scale(1.500)">${inn(coin(l,k))}</g>`);
 const c=k==='robot'?robotColors[l][0]:shirts[l][k],o=l==='comic'?'#111':l==='arcade'?'none':'#14204a',s=`stroke="${o}" stroke-width="${l==='comic'?5:3}" stroke-linejoin="round"`;
 if(l==='arcade')return wrap('0 0 130 150',`<g shape-rendering="crispEdges"><path d="M20 30h40v70H20z" fill="${c}"/><path d="M20 40h40v10H20zM20 60h40v10H20z" fill="#fff"/><path d="M10 90h60v10h30v10h20v30H10z" fill="#ff5c7a"/><path d="M10 130h110v10H10z" fill="#fff"/><path d="M60 100h10v10H60zM80 110h10v10H80z" fill="#fff"/></g>`);
 return wrap('0 0 130 150',`<g ${s}><path d="M18 20L58 14 62 92 20 96z" fill="${c}"/><path d="M19 38l40-5 1 13-40 5zM20 62l40-4 1 13-40 5z" fill="#fff"/><path d="M14 88q26 8 48-4 14 18 42 20 22 4 20 30H16q-8-22-2-46z" fill="${k==='robot'?robotColors[l][1]:'#e8453c'}"/><path d="M14 126h111v12H14z" fill="#fff"/></g><path d="M62 96l12-9M74 104l11-10M87 109l9-10" stroke="#fff" stroke-width="5" stroke-linecap="round"/>`);
};

// Sky, grass, stripes of the grass, posts.
const grounds={stickers:['#1f3fd1','#2f9a52','#2a8d4a','#fff'],stands:['#17606f','#1f7a5c','#1a6b50','#fff3cf'],buttons:['#7d421a','#1b6b3a','#186034','#f0c64a'],comic:['#8fd9ff','#3fae4a','#369c41','#fff'],arcade:['#120c2c','#1c1440','#1c1440','#5cf2a0'],calm:['#7a1b3d','#5a112b','#5a112b','#e3c27e']};
export const ground=l=>{const [sky,g1,g2,po]=grounds[l],o=l==='comic',w=l==='calm'?5:11;let s='';
 // seats and people behind the goal
 if(l==='stickers')s+=`<path d="M0 236V150q24-10 48 0t48 0 48 0 48 0 48 0 48 0 48 0 48 0 48 0v86z" fill="#1733ad"/>`+['#ffd02e','#ff7a63','#fff','#7fd6ff','#ffd02e','#ff7a63','#fff','#7fd6ff','#ffd02e'].map((c,i)=>`<g transform="translate(${i*48+6} ${168+i%2*14})"><circle r="13" fill="${c}"/><path d="M-20 70V32q0-15 20-15t20 15v38z" fill="${c}" opacity=".75"/></g>`).join('');
 if(l==='stands')s+=[0,1,2].map(r=>Array.from({length:14},(_,i)=>`<g transform="translate(${i*31+(r%2)*15-8} ${134+r*30})" opacity="${.45+r*.2}"><circle r="10" fill="${['#ff7d5e','#ffd98a','#8fd6ea','#cdb8ff'][(i*3+r)%4]}"/><path d="M-14 40V20q0-9 14-9t14 9v20z" fill="${['#0e4350','#134f5d'][i%2]}"/></g>`).join('')).join('')+'<path d="M0 214h390v24H0z" fill="#ff7d5e"/><path d="M0 214h390v5H0z" fill="#ffe6a8"/>';
 if(l==='buttons')s+='<g stroke="#5d2f10" stroke-width="2" fill="none" opacity=".7"><path d="M0 28q90 12 200 0t190 6M0 66q120-14 220 2t170-4M0 108q100 12 180 0t210 6M0 150q120-10 210 0t180 0M0 192q90 10 200 0t190 4"/></g><path d="M0 222h390v18H0z" fill="#4a240b"/>';
 if(l==='comic')s+='<path d="M0 238V176l22-16 18 14 24-26 26 22 20-10 26 18 24-22 22 14 26-20 24 20 26-14 22 16 24-20 22 18 26-24 22 22 16-10v80z" fill="#6a2bc2" stroke="#111" stroke-width="4"/>';
 if(l==='calm')s+='<path d="M0 236h390" stroke="#e3c27e" stroke-width="2"/>';
 s+=`<path d="M0 236h390v164H0z" fill="${g1}"/>`;
 if(l==='arcade'){for(let i=0;i<8;i++)s+=`<path d="M0 ${238+i*i*3.300}h390" stroke="#ff7ac0" stroke-width="1.500" opacity=".6"/>`;for(let i=-9;i<=9;i++)s+=`<path d="M${195+i*26} 238L${195+i*74} 400" stroke="#ff7ac0" stroke-width="1.500" opacity=".5"/>`}
 else if(l!=='calm')for(let i=-4;i<5;i+=2)s+=`<path d="M${195+i*42} 236h42L${195+(i+1)*96} 400H${195+i*96}z" fill="${g2}"/>`;
 if(o)s+='<path d="M0 236h390" stroke="#111" stroke-width="4"/>';
 const lc=l==='arcade'?'#6fe3f5':l==='calm'?'#e3c27e':'#fff',lw=l==='calm'?2:4;
 s+=`<g fill="none" stroke="${lc}" stroke-width="${lw}" opacity=".85"><path d="M-4 262H394M28 262L-20 330H410L362 262"/></g><ellipse cx="195" cy="362" rx="9" ry="3" fill="${lc}"/>`;
 // the goal: net, then frame
 let net='';for(let i=1;i<14;i++)net+=`M${45+i*21.400} 96L${72+i*17.500} 122V240`;for(let i=0;i<6;i++)net+=`M72 ${122+i*22}H318`;net+='M45 96L72 122V240L45 262M345 96L318 122V240L345 262';for(let i=1;i<6;i++)net+=`M45 ${96+i*27}L72 ${122+i*20}M345 ${96+i*27}L318 ${122+i*20}`;
 s+=`<path d="M45 96H345V262L318 240H72L45 262z" fill="#000" opacity="${l==='calm'?.12:.2}"/><path d="${net}" fill="none" stroke="${l==='arcade'?'#6fe3f5':l==='calm'?'#e3c27e':'#fff'}" stroke-width="1.500" opacity=".55"/>`;
 const fr='M45 264V94H345V264';if(o)s+=`<path d="${fr}" fill="none" stroke="#111" stroke-width="18" stroke-linecap="square"/>`;
 s+=`<path d="${fr}" fill="none" stroke="${po}" stroke-width="${w}" stroke-linecap="${l==='arcade'?'square':'round'}" stroke-linejoin="${l==='arcade'?'miter':'round'}"/>`;
 if(!o&&w>6&&l!=='arcade')s+=`<path d="M49 262V98H342" fill="none" stroke="#000" stroke-width="3" opacity=".14"/>`;
 return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 390 400" width="1170" height="1200"><rect width="390" height="400" fill="${sky}"/><svg x="0" y="0" width="390" height="240" viewBox="0 0 100 62" preserveAspectRatio="xMidYMin slice">${pattern(l).replaceAll('#fff',l==='arcade'?'#6fe3f5':'#fff')}</svg>${s}</svg>`};

// The goal of the poster.
const poster = (look) => {
  const frame = 'M10 98V10H190V98';
  const net = steps(1, 9).map((i) => `M${10 + i * 20} 10V96`).join('') + steps(1, 5).map((i) => `M10 ${10 + i * 18}H190`).join('');
  return wrap(
    '0 0 200 104',
    `<path d="M10 10H190V96H10z" opacity=".2"/><path d="${net}" stroke="#fff" stroke-width="1.5" opacity=".5"/>` +
      (look === 'comic' ? `<path d="${frame}" fill="none" stroke="#111" stroke-width="14" stroke-linecap="square"/>` : '') +
      `<path d="${frame}" fill="none" stroke="${grounds[look][3]}" stroke-width="${look === 'calm' ? 4 : 8}" stroke-linecap="round" stroke-linejoin="round"/>`,
  );
};

/** Opens a browser that draws SVG sources as images in app/assets/looks/. */
export const openPainter = async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  const draw = async (file, source, quality) => {
    const picture = await page.evaluate(async ({ source, quality }) => {
      const image = new Image();
      image.src = `data:image/svg+xml;base64,${source}`;
      await image.decode();
      const canvas = Object.assign(document.createElement('canvas'), { width: image.width, height: image.height });
      canvas.getContext('2d').drawImage(image, 0, 0);
      return canvas.toDataURL('image/webp', quality).split(',')[1];
    }, { source: Buffer.from(source).toString('base64'), quality });
    writeFileSync(path(`../app/assets/looks/${file}.webp`), Buffer.from(picture, 'base64'));
  };
  return { draw, close: () => browser.close() };
};

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const { draw, close } = await openPainter();
  for (const look of looks) {
    mkdirSync(path(`../app/assets/looks/${look}/penalty`), { recursive: true });
    await draw(`${look}/penalty/scene`, ground(look), 0.85);
    await draw(`${look}/penalty/goal`, poster(look), 0.88);
    for (const key of [...avatars, 'robot', 'neutral']) {
      await draw(`${look}/penalty/${key}_ready`, keeper(look, key, false), 0.88);
      await draw(`${look}/penalty/${key}_up`, keeper(look, key, true), 0.88);
      await draw(`${look}/penalty/${key}_dive`, diver(look, key), 0.88);
      // A button or a medal without a head is the avatar itself.
      if (key === 'neutral' && (look === 'buttons' || look === 'calm')) continue;
      await draw(`${look}/penalty/${key}_foot`, boot(look, key), 0.88);
    }
    console.log(look);
  }
  await close();
}
