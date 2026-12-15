// Re-captions the existing 1320x2868 App Store screenshots (real 1.0.4 screens) with new captions.
// Used once on 15 Dec 2026 to redraw the App Store captions on the existing 1.0.4 screenshots without recapturing.
// Usage: node recaption.js <dir with old 1320x2868 PNGs> <out dir>
const {chromium}=require('playwright'); const fs=require('fs');
const [SRC,OUT]=process.argv.slice(2);
const shots=[
 ['01-good-hour','01-good-hour','How today is likely to feel, and your <em>best hour.</em>'],
 ['02-shared-hour','02-shared-hour','Find the hour that suits you and <em>someone close.</em>'],
 ['03-hard-days','03-hard-days','Heavy day? It’s the day, not you. <em>See when it eases.</em>'],
 ['04-day-in-parts','04-day-in-parts','Plan around the <em>easier part</em> of your day.'],
 ['06-why-this','05-why-this','See the <em>reason</em> behind every reading.']];
(async()=>{
 fs.mkdirSync(OUT,{recursive:true});
 const b=await chromium.launch({proxy:process.env.HTTPS_PROXY?{server:process.env.HTTPS_PROXY,bypass:'localhost'}:undefined});
 const p=await b.newPage({viewport:{width:1320,height:2868},deviceScaleFactor:1});
 for(const [src,name,cap] of shots){
  const img=fs.readFileSync(`${SRC}/${src}.png`).toString('base64');
  await p.setContent(`<!doctype html><html><head><link href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght,SOFT@9..144,400,100&display=block" rel="stylesheet"><style>
  html,body{margin:0;width:1320px;height:2868px;overflow:hidden;background:url(data:image/png;base64,${img}) no-repeat}
  .mask{position:absolute;left:0;top:0;width:1320px;height:640px;background:#ece6dc}
  .cap{position:absolute;left:110px;right:110px;top:250px;height:330px;display:flex;align-items:center;justify-content:center;text-align:center;
   font-family:'Fraunces',serif;font-variation-settings:'SOFT' 100;font-weight:400;font-size:88px;line-height:1.14;color:#1f1b2e;letter-spacing:-0.5px}
  em{font-style:normal;color:#6f5fa8}
  </style></head><body><div class="mask"></div><div class="cap"><div>${cap}</div></div></body></html>`);
  await p.evaluate(()=>document.fonts.ready); await p.waitForTimeout(600);
  await p.screenshot({path:`${OUT}/${name}.png`});
 }
 await b.close(); console.log('done');
})();
