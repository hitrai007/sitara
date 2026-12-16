// Re-captions the existing 1320x2868 App Store screenshots (real 1.0.4 screens) with new captions.
// Used once on 15 Dec 2026 to redraw the App Store captions on the existing 1.0.4 screenshots without recapturing.
// Usage: node recaption.js <dir with old framed PNGs> <out dir> [ios|play]  (play added 16 Dec 2026)
const {chromium}=require('playwright'); const fs=require('fs');
const [SRC,OUT,PRESET='ios']=process.argv.slice(2);
// Geometry matches frame.js: ios 1320x2868 (caption 250+330, card from 660); play 1080x1920 (caption 120+230, card from 420).
const G={ios:{W:1320,H:2868,mask:640,side:110,capTop:250,capH:330,font:88},play:{W:1080,H:1920,mask:405,side:90,capTop:120,capH:230,font:68}}[PRESET];
const SHOTS={ios:[
 ['01-good-hour','01-good-hour','How today is likely to feel, and your <em>best hour.</em>'],
 ['02-shared-hour','02-shared-hour','Find the hour that suits you and <em>someone close.</em>'],
 ['03-hard-days','03-hard-days','Heavy day? It’s the day, not you. <em>See when it eases.</em>'],
 ['04-day-in-parts','04-day-in-parts','Plan around the <em>easier part</em> of your day.'],
 ['06-why-this','05-why-this','See the <em>reason</em> behind every reading.']],
 play:[
 ['01-today','01-today','How today is likely to feel, and your <em>best hour.</em>'],
 ['06-you-and-a-friend','02-you-and-a-friend','Find the hour that suits you and <em>someone close.</em>'],
 ['02-hard-days','03-hard-days','Heavy day? It’s the day, not you. <em>See when it eases.</em>'],
 ['03-day-in-parts','04-day-in-parts','Plan around the <em>easier part</em> of your day.'],
 ['05-why-this','05-why-this','See the <em>reason</em> behind every reading.']]};
const shots=SHOTS[PRESET];
(async()=>{
 fs.mkdirSync(OUT,{recursive:true});
 const b=await chromium.launch({proxy:process.env.HTTPS_PROXY?{server:process.env.HTTPS_PROXY,bypass:'localhost'}:undefined});
 const p=await b.newPage({viewport:{width:G.W,height:G.H},deviceScaleFactor:1});
 for(const [src,name,cap] of shots){
  const img=fs.readFileSync(`${SRC}/${src}.png`).toString('base64');
  await p.setContent(`<!doctype html><html><head><link href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght,SOFT@9..144,400,100&display=block" rel="stylesheet"><style>
  html,body{margin:0;width:${G.W}px;height:${G.H}px;overflow:hidden;background:url(data:image/png;base64,${img}) no-repeat}
  .mask{position:absolute;left:0;top:0;width:${G.W}px;height:${G.mask}px;background:#ece6dc}
  .cap{position:absolute;left:${G.side}px;right:${G.side}px;top:${G.capTop}px;height:${G.capH}px;display:flex;align-items:center;justify-content:center;text-align:center;
   font-family:'Fraunces',serif;font-variation-settings:'SOFT' 100;font-weight:400;font-size:${G.font}px;line-height:1.14;color:#1f1b2e;letter-spacing:-0.5px}
  em{font-style:normal;color:#6f5fa8}
  </style></head><body><div class="mask"></div><div class="cap"><div>${cap}</div></div></body></html>`);
  await p.evaluate(()=>document.fonts.ready); await p.waitForTimeout(600);
  await p.screenshot({path:`${OUT}/${name}.png`});
 }
 await b.close(); console.log('done');
})();
