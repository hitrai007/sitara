const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const SRC = '/mnt/project-files';
const OUT = process.argv[2] || '/mnt/project-files/brand';
const strip = s => s.replace(/<\?xml[^>]*>/, '').replace(/<metadata>[\s\S]*?<\/metadata>/g, '');
const read = p => strip(fs.readFileSync(path.join(SRC, p), 'utf8'));
const svgSized = (svg, w, h) => svg.replace(/<svg /, `<svg style="display:block" width="${w}" height="${h}" `).replace(/ width="512" height="512"/, '');

const ICON = read('logo/concepts/bindu/paper/icon-full.svg');
const ICON_SMALL = read('logo/concepts/bindu/paper/icon-small-full.svg');
const MARK = read('logo/concepts/bindu/paper/icon-foreground.svg');
const LOCK_L = read('sitara-web/public/lockup-light.svg');
const LOCK_D = read('sitara-web/public/lockup-dark.svg');

const C = { paper: '#f6f2ec', ink: '#1f1b2e', accent: '#6f5fa8', rule: '#e3dcd1', night: '#1f1b2e', nightInk: '#efebf5', nightAccent: '#ab9ce0' };
const FONT = `<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght,SOFT@9..144,300..600,0..100&display=block">`;

function page(w, h, body, bg = C.paper, transparent = false) {
  return `<!doctype html><html><head><meta charset="utf-8">${FONT}<style>
  html,body{margin:0;padding:0;width:${w}px;height:${h}px;overflow:hidden;background:${transparent ? 'transparent' : bg}}
  .tag{font-family:'Fraunces',Georgia,serif;font-weight:400;font-variation-settings:'SOFT' 100;letter-spacing:-0.02em;line-height:1;white-space:nowrap;margin:0}
  .tag em{font-style:normal;color:var(--a)}
  </style></head><body>${body}</body></html>`;
}

// Square icon export (reuse of the decided app icon, unchanged)
const iconPage = (s, svg = ICON) => page(s, s, svgSized(svg, s, s));

// Transparent mark / lockup exports
const markPage = (s) => page(s, s, svgSized(MARK, s, s), null, true);
const lockPage = (w, dark, transparent = true) => {
  const h = Math.round(w * 96 / 239.2);
  return [page(w, h, svgSized(dark ? LOCK_D : LOCK_L, w, h), dark ? C.night : C.paper, transparent), h];
};

// Banner: lockup above tagline, centred inside a safe box.
// opts: safeW, safeH (centred safe area), cx/cy offset, layout 'stack'|'row', dark
function banner(w, h, o) {
  const dark = !!o.dark;
  const bg = dark ? C.night : C.paper, ink = dark ? C.nightInk : C.ink, acc = dark ? C.nightAccent : C.accent;
  const lock = dark ? LOCK_D : LOCK_L;
  const sw = o.safeW || w, sh = o.safeH || h;
  const cx = (o.cx ?? 0.5) * w, cy = (o.cy ?? 0.5) * h;
  let inner;
  if (o.layout === 'row') {
    const th = o.tagSize; const lh = o.lockH; const lw = lh * 239.2 / 96;
    inner = `<div style="display:flex;align-items:center;gap:${o.gap}px">
      ${svgSized(lock, lw, lh)}
      <div style="width:1.5px;height:${th * 1.3}px;background:${dark ? 'rgba(239,235,245,.25)' : C.rule}"></div>
      <p class="tag" style="font-size:${th}px;color:${ink};--a:${acc};transform:translateY(-${th * 0.04}px)">How is your <em>day</em>?</p></div>`;
  } else {
    const th = o.tagSize; const lh = o.lockH; const lw = lh * 239.2 / 96;
    inner = `<div style="display:flex;flex-direction:column;align-items:center">
      ${svgSized(lock, lw, lh)}
      <p class="tag" style="font-size:${th}px;color:${ink};--a:${acc};margin-top:${o.gap}px">How is your <em>day</em>?</p></div>`;
  }
  // Optional soft day arc with the Bindu dot (motif from D60), very faint.
  let arc = '';
  if (o.arc) {
    const r = w * 1.1, ay = h + r - h * o.arc; // arc peak at h*(1-o.arc) from top
    const stroke = dark ? 'rgba(239,235,245,.10)' : 'rgba(111,95,168,.16)';
    const bx = w * 0.70; const by = ay - Math.sqrt(r * r - (bx - w / 2) ** 2);
    const dr = Math.max(4, h * 0.012);
    arc = `<svg width="${w}" height="${h}" style="position:absolute;inset:0"><circle cx="${w / 2}" cy="${ay}" r="${r}" fill="none" stroke="${stroke}" stroke-width="${Math.max(1.5, h * 0.003)}"/><circle cx="${bx}" cy="${by}" r="${dr}" fill="${acc}" opacity=".85"/></svg>`;
  }
  const guide = o.showSafe ? `<div style="position:absolute;left:${(w - sw) / 2}px;top:${(h - sh) / 2}px;width:${sw}px;height:${sh}px;outline:2px dashed red"></div>` : '';
  return page(w, h, `<div style="position:relative;width:${w}px;height:${h}px;background:${bg}">${arc}
    <div style="position:absolute;left:${cx}px;top:${cy}px;transform:translate(-50%,-50%)">${inner}</div>${guide}</div>`, bg);
}

const jobs = [];
const add = (file, w, h, html, omitBg = false) => jobs.push({ file, w, h, html, omitBg });

// 01 logo
for (const s of [512, 1024, 2048]) add(`01-logo/app-icon-${s}.png`, s, s, iconPage(s));
for (const s of [512, 1024]) add(`01-logo/mark-transparent-${s}.png`, s, s, markPage(s), true);
for (const [w, dark] of [[1200, false], [2400, false], [1200, true], [2400, true]]) {
  const [html, h] = lockPage(w, dark); add(`01-logo/wordmark-${dark ? 'dark' : 'light'}-transparent-${w}w.png`, w, h, html, true);
}

// 02 profile pictures (decided icon, circle-safe by design: mark sits inside the 66/108 adaptive safe circle)
const prof = [['instagram', 1080], ['facebook', 720], ['linkedin-company-logo', 400], ['x-twitter', 400], ['youtube', 800], ['whatsapp-business', 640], ['generic-master', 1024]];
for (const [n, s] of prof) add(`02-profile-pictures/${n}-${s}x${s}.png`, s, s, iconPage(s));

// 03 covers and banners
add('03-covers/linkedin-company-cover-1128x191.png', 1128, 191, banner(1128, 191, { layout: 'row', lockH: 66, tagSize: 44, gap: 34, cx: 0.56 }));
add('03-covers/facebook-cover-1640x924.png', 1640, 924, banner(1640, 924, { lockH: 120, tagSize: 112, gap: 22, arc: 0.22 }));
add('03-covers/x-header-1500x500.png', 1500, 500, banner(1500, 500, { lockH: 96, tagSize: 92, gap: 16, cy: 0.46, arc: 0.18 }));
add('03-covers/youtube-banner-2560x1440.png', 2560, 1440, banner(2560, 1440, { lockH: 120, tagSize: 120, gap: 22, arc: 0.30 }));

// 04 dev and store
add('04-dev-and-store/google-play/developer-page-icon-512x512.png', 512, 512, iconPage(512));
add('04-dev-and-store/google-play/developer-page-header-4096x2304.png', 4096, 2304, banner(4096, 2304, { lockH: 300, tagSize: 290, gap: 56, arc: 0.25 }));
add('04-dev-and-store/google-play/feature-graphic-1024x500.png', 1024, 500, banner(1024, 500, { lockH: 84, tagSize: 80, gap: 14, cy: 0.47, arc: 0.18 }));
add('04-dev-and-store/google-play/app-icon-512x512.png', 512, 512, iconPage(512));
add('04-dev-and-store/apple/app-store-icon-1024x1024.png', 1024, 1024, iconPage(1024));
add('04-dev-and-store/google-oauth-firebase/consent-screen-logo-120x120.png', 120, 120, iconPage(120));
add('04-dev-and-store/google-oauth-firebase/account-avatar-512x512.png', 512, 512, iconPage(512));
add('04-dev-and-store/supabase/avatar-512x512.png', 512, 512, iconPage(512));
add('04-dev-and-store/meta-developer/app-icon-1024x1024.png', 1024, 1024, iconPage(1024));
add('04-dev-and-store/github/avatar-500x500.png', 500, 500, iconPage(500));

// safe-area previews (not for upload)
add('_previews/youtube-safe-area-check.png', 2560, 1440, banner(2560, 1440, { lockH: 120, tagSize: 120, gap: 22, arc: 0.30, safeW: 1546, safeH: 423, showSafe: true }));
add('_previews/facebook-safe-area-check.png', 1640, 924, banner(1640, 924, { lockH: 120, tagSize: 112, gap: 22, arc: 0.22, safeW: 1640, safeH: 624, showSafe: true }));

(async () => {
  const b = await chromium.launch();
  for (const j of jobs) {
    const p = await b.newPage({ viewport: { width: j.w, height: j.h }, deviceScaleFactor: 1 });
    await p.setContent(j.html, { waitUntil: 'networkidle' });
    await p.evaluate(() => document.fonts.ready);
    const f = path.join(OUT, j.file);
    fs.mkdirSync(path.dirname(f), { recursive: true });
    await p.screenshot({ path: f, omitBackground: j.omitBg, clip: { x: 0, y: 0, width: j.w, height: j.h } });
    await p.close();
    console.log(j.file);
  }
  await b.close();
})();
