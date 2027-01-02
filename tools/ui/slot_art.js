// Draws the slot machine and its cards as SVG and saves them for the game.
// Run: node tools/ui/slot_art.js   (needs playwright with Chromium, and ffmpeg)
// Shapes only, no words: the game writes those. Places match scripts/ui/cabinet.gd and gain_card.gd.
const { chromium } = require('playwright');
const { execFileSync } = require('child_process');
const path = require('path');
const fs = require('fs');

const OUT = path.join(__dirname, '../../assets/ui/slots');
const n = (v) => v.toFixed(1);

/** A curl that winds inwards from (x, y), leaving in direction `turn` (degrees). `hand` is 1 or -1. */
function curl(x, y, radius, turn, hand = 1, winds = 1.35) {
  const a = (turn * Math.PI) / 180;
  const cx = x - Math.sin(a) * radius * hand, cy = y + Math.cos(a) * radius * hand;
  let d = `M${n(x)} ${n(y)}`;
  const from = Math.atan2(y - cy, x - cx);
  for (let i = 1; i <= 40; i++) {
    const s = i / 40, r = radius * (1 - 0.8 * s), t = from + hand * s * winds * 2 * Math.PI;
    d += `L${n(cx + Math.cos(t) * r)} ${n(cy + Math.sin(t) * r)}`;
  }
  return d;
}

const stops = (list) => list.map(([at, c, o = 1]) => `<stop offset="${at}" stop-color="${c}" stop-opacity="${o}"/>`).join('');

function defs(metal) {
  const [light, mid, dark, line] = metal;
  return `<defs>
  <linearGradient id="metal" x1="0" y1="0" x2="0" y2="1">${stops([[0, light], [0.45, mid], [0.55, dark], [0.75, mid], [1, dark]])}</linearGradient>
  <linearGradient id="soft" x1="0" y1="0" x2="0" y2="1">${stops([[0, light], [1, mid]])}</linearGradient>
  <linearGradient id="red" x1="0" y1="0" x2="0" y2="1">${stops([[0, '#b3201c'], [0.5, '#8a1216'], [1, '#4d070c']])}</linearGradient>
  <linearGradient id="cream" x1="0" y1="0" x2="0" y2="1">${stops([[0, '#fff3d0'], [0.6, '#f0d69c'], [1, '#c99d5b']])}</linearGradient>
  <linearGradient id="creamdark" x1="0" y1="0" x2="0" y2="1">${stops([[0, '#c89a58'], [1, '#8a6030']])}</linearGradient>
  <radialGradient id="gem" cx="0.35" cy="0.3" r="0.8">${stops([[0, '#ffb3a8'], [0.35, '#f0322c'], [1, '#6d060e']])}</radialGradient>
  <filter id="emboss" x="-20%" y="-20%" width="140%" height="140%" color-interpolation-filters="sRGB">
    <feMorphology in="SourceAlpha" operator="dilate" radius="2.2" result="fat"/>
    <feFlood flood-color="${line}"/><feComposite in2="fat" operator="in" result="edge"/>
    <feGaussianBlur in="fat" stdDeviation="4"/><feOffset dy="4"/><feComponentTransfer><feFuncA type="linear" slope="0.7"/></feComponentTransfer>
    <feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 1 0" result="shadow"/>
    <feGaussianBlur in="SourceAlpha" stdDeviation="1.8" result="bump"/>
    <feDiffuseLighting in="bump" surfaceScale="4" diffuseConstant="1.25" lighting-color="#fff" result="shade"><feDistantLight azimuth="240" elevation="52"/></feDiffuseLighting>
    <feComposite in="shade" in2="SourceGraphic" operator="arithmetic" k1="1" result="lit"/>
    <feSpecularLighting in="bump" surfaceScale="5" specularConstant="0.9" specularExponent="22" lighting-color="#fffbe6" result="shine"><feDistantLight azimuth="240" elevation="50"/></feSpecularLighting>
    <feComposite in="shine" in2="lit" operator="arithmetic" k2="1" k3="1"/><feComposite in2="SourceAlpha" operator="in" result="face"/>
    <feMerge><feMergeNode in="shadow"/><feMergeNode in="edge"/><feMergeNode in="face"/></feMerge>
  </filter>
  <filter id="cut" x="-20%" y="-20%" width="140%" height="140%" color-interpolation-filters="sRGB">
    <feMorphology in="SourceAlpha" operator="dilate" radius="2.2" result="fat"/>
    <feFlood flood-color="${line}"/><feComposite in2="fat" operator="in" result="edge"/>
    <feGaussianBlur in="fat" stdDeviation="4"/><feOffset dy="4"/><feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 0.7 0" result="shadow"/>
    <feMerge><feMergeNode in="shadow"/><feMergeNode in="edge"/><feMergeNode in="SourceGraphic"/></feMerge>
  </filter>
  <filter id="haze"><feGaussianBlur stdDeviation="5"/></filter>
  </defs>`;
}

const metalFill = (shape) => `<g filter="url(#emboss)" fill="url(#metal)">${shape}</g>`;
const metalLine = (d, width) => `<g filter="url(#emboss)" fill="none" stroke="url(#soft)" stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round"><path d="${d}"/></g>`;

/** Gold work in all four corners. It is mirrored first and lit afterwards, so the light always comes from above. */
function corners([x, y, w, h], s, jewel) {
  const plate = `M0 0H${s}C${s * 0.8} ${s * 0.1} ${s * 0.72} ${s * 0.3} ${s * 0.46} ${s * 0.34}C${s * 0.36} ${s * 0.36} ${s * 0.36} ${s * 0.36} ${s * 0.34} ${s * 0.46}C${s * 0.3} ${s * 0.72} ${s * 0.1} ${s * 0.8} 0 ${s}Z`;
  const lines = [curl(s * 0.2, s * 0.1, s * 0.12, 0, 1), curl(s * 0.1, s * 0.2, s * 0.12, 90, -1), curl(s * 0.44, s * 0.3, s * 0.1, 0, 1), curl(s * 0.3, s * 0.44, s * 0.1, 90, -1)].join('');
  const four = (shape) => [[x, y, 1, 1], [x + w, y, -1, 1], [x, y + h, 1, -1], [x + w, y + h, -1, -1]]
    .map(([a, b, c, d]) => `<g transform="translate(${a} ${b}) scale(${c} ${d})">${shape}</g>`).join('');
  return metalFill(four(`<path d="${plate}"/>`)) + `<g filter="url(#emboss)" fill="none" stroke="url(#soft)" stroke-width="${s * 0.045}" stroke-linecap="round">${four(`<path d="${lines}"/>`)}</g>`
    + (jewel ? `<g filter="url(#cut)" fill="url(#gem)">${four(`<circle cx="${s * 0.13}" cy="${s * 0.13}" r="${s * 0.07}"/>`)}</g>` : '');
}

const ring = (x, y, w, h, r, t) => `<path fill-rule="evenodd" d="${round(x, y, w, h, r)}${round(x + t, y + t, w - 2 * t, h - 2 * t, Math.max(1, r - t))}"/>`;
const round = (x, y, w, h, r) => `M${x + r} ${y}h${w - 2 * r}a${r} ${r} 0 0 1 ${r} ${r}v${h - 2 * r}a${r} ${r} 0 0 1 ${-r} ${r}h${-(w - 2 * r)}a${r} ${r} 0 0 1 ${-r} ${-r}v${-(h - 2 * r)}a${r} ${r} 0 0 1 ${r} ${-r}Z`;
const gem = (x, y, w, h) => `<g filter="url(#cut)"><path fill="url(#gem)" d="M${x} ${y - h}L${x + w} ${y}L${x} ${y + h}L${x - w} ${y}Z"/></g><path fill="#fff" opacity=".35" d="M${x} ${y - h * 0.8}L${x} ${y}L${x - w * 0.75} ${y}Z"/>`;

/** A plate with pointed ends, as wide as `w` in the middle of x. */
const plaque = (x, y, w, h, cut) => `M${x - w / 2 + cut} ${y}H${x + w / 2 - cut}L${x + w / 2} ${y + h * 0.5}L${x + w / 2 - cut} ${y + h}H${x - w / 2 + cut}L${x - w / 2} ${y + h * 0.5}Z`;

function ribbon(x, y, w, h) {
  const t = 46, d = 16, l = x - w / 2, r = x + w / 2;
  const tail = (at, way) => `<path fill="url(#creamdark)" d="M${at + 34 * way} ${y + d}H${at - t * way}L${at - (t - 20) * way} ${y + d + h / 2}L${at - t * way} ${y + d + h}H${at + 34 * way}Z"/><path fill="#5e3c18" d="M${at} ${y + h}H${at + 34 * way}V${y + h + d}Z"/>`;
  return `<g filter="url(#cut)">${tail(l, 1)}${tail(r, -1)}</g><g filter="url(#cut)"><path fill="url(#cream)" d="M${l} ${y}Q${x} ${y + 9} ${r} ${y}V${y + h}Q${x} ${y + h + 9} ${l} ${y + h}Z"/></g>`;
}

/** A golden wing that leaves (x, y) to the left, or to the right with way -1. */
function wing(x, y, way) {
  let all = '';
  for (const [count, long, first, wide, step] of [[7, 235, 24, 44, 9], [6, 175, 20, 36, 11], [5, 115, 14, 30, 14]]) {
    for (let i = count - 1; i >= 0; i--) {
      const l = long * (1 - 0.085 * i);
      all += `<g filter="url(#emboss)"><path transform="translate(${x} ${y}) scale(${way} 1) rotate(${first - i * step})" fill="url(#soft)" d="M8 ${-wide * 0.3}C${-l * 0.4} ${-wide * 0.55} ${-l * 0.8} ${-wide * 0.6} ${-l} ${-wide * 0.35}C${-l * 0.9} ${wide * 0.25} ${-l * 0.5} ${wide * 0.45} 8 ${wide * 0.4}Z"/></g>`;
    }
  }
  return all;
}

const GOLD = ['#ffe9a0', '#f0b53c', '#9a5a12', '#3b1a05'];

// The middle of the screen is at (820, 520).
function cabinet() {
  const box = [58, 196, 1524, 743], [x, y, w, h] = box, mid = 820;
  let wires = '';
  for (const s of [1, -1]) {
    wires += `M${mid + 20 * s} 100C${mid + 50 * s} 100 ${mid + 60 * s} 62 ${mid + 92 * s} 62` + curl(mid + 92 * s, 62, 17, s > 0 ? 0 : 180, s, 1.2)
      + `M${mid + 70 * s} 100C${mid + 130 * s} 100 ${mid + 140 * s} 78 ${mid + 176 * s} 78` + curl(mid + 176 * s, 78, 13, s > 0 ? 0 : 180, s, 1.2)
      + `M${mid + 150 * s} 102H${mid + 250 * s}`;
  }
  wires = metalLine(wires, 8);
  return `<svg xmlns="http://www.w3.org/2000/svg" width="1640" height="1040">${defs(GOLD)}
  <radialGradient id="pit" cx="0.5" cy="0.45" r="0.75">${stops([[0, '#4a1418'], [0.6, '#21080c'], [1, '#0c0305']])}</radialGradient>
  <path filter="url(#cut)" fill="url(#red)" d="${round(x, y, w, h, 14)}"/>
  <path fill="url(#pit)" d="${round(x + 58, y + 56, w - 116, h - 112, 10)}"/>
  <path fill="none" stroke="#000" stroke-opacity=".6" stroke-width="22" filter="url(#haze)" d="${round(x + 66, y + 64, w - 132, h - 128, 10)}"/>
  ${metalFill(ring(x, y, w, h, 14, 11))}${metalFill(ring(x + 17, y + 17, w - 34, h - 34, 9, 3))}${metalFill(ring(x + 50, y + 48, w - 100, h - 96, 12, 9))}
  ${corners([x - 8, y - 8, w + 16, h + 16], 128, true)}
  ${wing(480, 186, 1)}${wing(1160, 186, -1)}
  ${wires}${gem(mid, 74, 20, 30)}
  ${metalFill(`<path d="${plaque(mid, 102, 860, 130, 44)}"/>`)}
  <path fill="url(#red)" d="${plaque(mid, 114, 826, 106, 38)}"/><path fill="none" stroke="#f0b53c" stroke-width="3" d="${plaque(mid, 121, 806, 92, 34)}"/>
  ${gem(mid - 386, 167, 11, 17)}${gem(mid + 386, 167, 11, 17)}
  ${ribbon(mid, 212, 430, 50)}${ribbon(mid, 926, 470, 62)}
  </svg>`;
}

function star(x, y, r, on) {
  let d = '';
  for (let i = 0; i < 10; i++) {
    const a = -Math.PI / 2 + (i * Math.PI) / 5, q = i % 2 ? r * 0.47 : r;
    d += `${i ? 'L' : 'M'}${n(x + Math.cos(a) * q)} ${n(y + Math.sin(a) * q)}`;
  }
  return on ? `<g filter="url(#emboss)"><path fill="#ffc22e" d="${d}Z"/></g>` : `<path fill="#000" fill-opacity=".4" stroke="#fff" stroke-opacity=".38" stroke-width="2" d="${d}Z"/>`;
}

const CARDS = {
  mid: { metal: ['#eef7ff', '#8fb6d4', '#3f6481', '#0d1c2b'], back: ['#3f9fdc', '#17466f', '#0a1f35'], floor: ['#1d3c5a', '#0d2136'], plate: '#1c4262', stars: 1, glow: '#9fe0ff' },
  solid: { metal: ['#ffe2a0', '#cf8c35', '#6f3d0e', '#2c1403'], back: ['#ffc64a', '#8c500f', '#351a05'], floor: ['#57310d', '#2b1504'], plate: '#5d3409', stars: 3, glow: '#ffd978' },
  goated: { metal: ['#fff2b4', '#ffc02e', '#a8620b', '#3b1405'], back: ['#ff6a3c', '#a10f18', '#3c0309'], floor: ['#7b0d16', '#3a040a'], plate: '#8a0f18', stars: 5, glow: '#ffe07a' },
};

// The card is 420 by 568 with 10 around it. The picture's middle is at (210, 212).
function card(look) {
  const px = 220, py = 222;
  let rays = '';
  for (let i = 0; i < 18; i++) {
    const a = (i * Math.PI) / 9 + 0.1, b = a + (i % 2 ? 0.1 : 0.17), r = 270;
    rays += `<path d="M${px} ${py}L${n(px + Math.cos(a) * r)} ${n(py + Math.sin(a) * r)}L${n(px + Math.cos(b) * r)} ${n(py + Math.sin(b) * r)}Z"/>`;
  }
  let stars = '';
  for (let i = 0; i < 5; i++) stars += star(px + (i - 2) * 38, 88, 17, i < look.stars);
  return `<svg xmlns="http://www.w3.org/2000/svg" width="440" height="588">${defs(look.metal)}
  <radialGradient id="back" gradientUnits="userSpaceOnUse" cx="${px}" cy="${py}" r="250">${stops([[0, look.glow], [0.3, look.back[0]], [0.68, look.back[1]], [1, look.back[2]]])}</radialGradient>
  <radialGradient id="beam" gradientUnits="userSpaceOnUse" cx="${px}" cy="${py}" r="230">${stops([[0, look.glow, 0.75], [1, look.glow, 0]])}</radialGradient>
  <linearGradient id="floor" x1="0" y1="0" x2="0" y2="1">${stops([[0, look.floor[0]], [1, look.floor[1]]])}</linearGradient>
  <clipPath id="in"><path d="${round(16, 16, 408, 556, 14)}"/></clipPath>
  <path filter="url(#cut)" fill="${look.back[2]}" d="${round(10, 10, 420, 568, 18)}"/>
  <g clip-path="url(#in)"><rect x="10" y="10" width="420" height="390" fill="url(#back)"/><g fill="url(#beam)">${rays}</g>
  <rect x="10" y="392" width="420" height="190" fill="url(#floor)"/></g>
  ${metalFill(ring(10, 10, 420, 568, 18, 9))}${metalFill(ring(25, 25, 390, 538, 9, 3))}
  ${metalFill('<path d="M28 389H412V395H28Z"/>')}
  ${corners([12, 12, 416, 564], 62, false)}
  ${metalFill(`<path d="${plaque(px, 12, 236, 50, 20)}"/>`)}<path fill="${look.plate}" d="${plaque(px, 18, 218, 38, 16)}"/>
  ${metalFill(`<path d="${plaque(px, 370, 196, 44, 20)}"/>`)}<path fill="${look.plate}" d="${plaque(px, 375.5, 180, 33, 15)}"/>
  ${stars}</svg>`;
}

// The arm turns around (50, 300).
function lever() {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="100" height="330">${defs(['#ffffff', '#b9bec8', '#5b616d', '#15171c'])}
  <radialGradient id="ball" cx="0.36" cy="0.3" r="0.78">${stops([[0, '#fff6c8'], [0.3, '#ffc93c'], [0.75, '#d47f0c'], [1, '#7a3d04']])}</radialGradient>
  <linearGradient id="arm" x1="0" x2="1">${stops([[0, '#6a707c'], [0.35, '#fff'], [0.6, '#aeb4bf'], [1, '#4b505a']])}</linearGradient>
  <g filter="url(#emboss)"><path fill="url(#arm)" d="M40 300L43 60H57L60 300Z"/></g><g filter="url(#emboss)"><circle cx="50" cy="48" r="36" fill="url(#ball)"/></g></svg>`;
}

function socket() {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="100" height="150">${defs(['#ffffff', '#b9bec8', '#5b616d', '#15171c'])}
  ${metalFill(`<path d="${round(8, 14, 66, 122, 24)}"/>`)}<path fill="#1a1c22" d="${round(32, 32, 20, 86, 10)}"/></svg>`;
}

(async () => {
  fs.mkdirSync(OUT, { recursive: true });
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1700, height: 1100 } });
  const parts = { cabinet: cabinet(), lever: lever(), socket: socket() };
  for (const id in CARDS) parts[`card_${id}`] = card(CARDS[id]);
  for (const name in parts) {
    await page.setContent(`<style>body{margin:0;background:transparent}svg{display:block}</style>${parts[name]}`);
    const png = `/tmp/slot_${name}.png`;
    await page.locator('svg').screenshot({ path: png, omitBackground: true });
    execFileSync('ffmpeg', ['-y', '-v', 'error', '-i', png, '-c:v', 'libwebp', '-quality', '90', path.join(OUT, `${name}.webp`)]);
  }
  // All of it on one sheet, to look at.
  const all = Object.keys(parts).map((p) => `<img src="data:image/png;base64,${fs.readFileSync(`/tmp/slot_${p}.png`).toString('base64')}">`).join('');
  await page.setViewportSize({ width: 1640, height: 1650 });
  await page.setContent(`<body style="margin:0;background:#3c4a2a">${all}`);
  await page.screenshot({ path: '/tmp/slot_sheet.png' });
  await browser.close();
})();
