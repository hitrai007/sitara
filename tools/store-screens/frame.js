// Puts each crop in a paper card under a Fraunces caption: 1080x1920 (9:16) PNGs for Play.
// Usage (from this folder, after crop.py): node frame.js ../../store/play/screenshots
const {chromium}=require('playwright'); const fs=require('fs'); const OUT=process.argv[2]||'out';
const caps=[
 ['How your day will feel, and <em>when it turns.</em>','1'],
 ['Hard days, said kindly. <em>It’s the sky, not you.</em>','2'],
 ['The whole day, <em>part by part.</em>','3'],
 ['One small, <em>free</em> thing for today.','4'],
 ['The reasons, <em>in plain words.</em>','5'],
 ['Find the hour you share with <em>someone close.</em>','6'],
 ['Tell Sitara how <em>yesterday</em> really felt.','7'],
 ['Share your day as a <em>simple card.</em>','8'],
];
const names=['01-today','02-hard-days','03-day-in-parts','04-small-thing','05-why-this','06-you-and-a-friend','07-yesterday','08-share-card'];
(async()=>{
 const b=await chromium.launch({proxy:{server:process.env.HTTPS_PROXY,bypass:'localhost'}});
 const p=await b.newPage({viewport:{width:1080,height:1920},deviceScaleFactor:1});
 for(let i=0;i<caps.length;i++){
  const img=fs.readFileSync(`crops/${caps[i][1]}.png`).toString('base64');
  await p.setContent(`<!doctype html><html><head><link href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght,SOFT@9..144,400,100&display=block" rel="stylesheet"><style>
  html,body{margin:0;width:1080px;height:1920px;background:#ece6dc;overflow:hidden}
  .cap{position:absolute;left:90px;right:90px;top:120px;height:230px;display:flex;align-items:center;justify-content:center;text-align:center;
   font-family:'Fraunces',serif;font-variation-settings:'SOFT' 100;font-weight:400;font-size:68px;line-height:1.14;color:#1f1b2e;letter-spacing:-0.5px}
  em{font-style:normal;color:#6f5fa8}
  .card{position:absolute;left:60px;top:420px;width:960px;height:1560px;border-radius:52px 52px 0 0;overflow:hidden;background:#f6f2ec;
   box-shadow:0 0 0 2px #e0d8cc, 0 30px 80px rgba(31,27,46,.10)}
  .card img{display:block;width:960px;margin-top:20px}
  </style></head><body><div class="cap"><div>${caps[i][0]}</div></div><div class="card"><img src="data:image/png;base64,${img}"></div></body></html>`);
  await p.evaluate(()=>document.fonts.ready); await p.waitForTimeout(500);
  await p.screenshot({path:`${OUT}/${names[i]}.png`});
 }
 await b.close();
})();
