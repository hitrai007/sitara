// Puts each crop in a paper card under a Fraunces caption.
// Usage (from this folder, after `python3 crop.py <preset>`):
//   node frame.js play ../../store/play/screenshots       -> 1080x1920 (Google Play, 9:16)
//   node frame.js ios  ../../store/appstore/screenshots   -> 1320x2868 (App Store, 6.9-inch iPhone)
const {chromium}=require('playwright'); const fs=require('fs');
const preset=process.argv[2]||'play'; const OUT=process.argv[3]||'out';
const P={
 play:{W:1080,H:1920,capTop:120,capH:230,font:68,side:90,cardX:60,cardTop:420,cardW:960,radius:52,
  shots:[
   ['01-today','How your day will feel, and <em>when it turns.</em>'],
   ['02-hard-days','Hard days, said kindly. <em>It’s the sky, not you.</em>'],
   ['03-day-in-parts','The whole day, <em>part by part.</em>'],
   ['04-small-thing','One small, <em>free</em> thing for today.'],
   ['05-why-this','The reasons, <em>in plain words.</em>'],
   ['06-you-and-a-friend','Find the hour you share with <em>someone close.</em>'],
   ['07-yesterday','Tell Sitara how <em>yesterday</em> really felt.'],
   ['08-share-card','Share your day as a <em>simple card.</em>']]},
 ios:{W:1320,H:2868,capTop:250,capH:330,font:88,side:110,cardX:72,cardTop:660,cardW:1176,radius:64,
  shots:[
   ['01-good-hour','Your good hour, <em>to the minute.</em>'],
   ['02-shared-hour','Find the hour you share with <em>someone close.</em>'],
   ['03-hard-days','Hard days, said kindly. <em>It’s the sky, not you.</em>'],
   ['04-day-in-parts','The whole day, <em>part by part.</em>'],
   ['05-small-thing','One small, <em>free</em> thing for today.'],
   ['06-why-this','The reasons, <em>in plain words.</em>'],
   ['07-yesterday','Tell Sitara how <em>yesterday</em> felt.'],
   ['08-share-card','Share your day as a <em>simple card.</em>']]},
}[preset];
(async()=>{
 fs.mkdirSync(OUT,{recursive:true});
 const b=await chromium.launch({proxy:process.env.HTTPS_PROXY?{server:process.env.HTTPS_PROXY,bypass:'localhost'}:undefined});
 const p=await b.newPage({viewport:{width:P.W,height:P.H},deviceScaleFactor:1});
 for(let i=0;i<P.shots.length;i++){
  const [name,cap]=P.shots[i];
  const img=fs.readFileSync(`crops/${preset}/${i+1}.png`).toString('base64');
  await p.setContent(`<!doctype html><html><head><link href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght,SOFT@9..144,400,100&display=block" rel="stylesheet"><style>
  html,body{margin:0;width:${P.W}px;height:${P.H}px;background:#ece6dc;overflow:hidden}
  .cap{position:absolute;left:${P.side}px;right:${P.side}px;top:${P.capTop}px;height:${P.capH}px;display:flex;align-items:center;justify-content:center;text-align:center;
   font-family:'Fraunces',serif;font-variation-settings:'SOFT' 100;font-weight:400;font-size:${P.font}px;line-height:1.14;color:#1f1b2e;letter-spacing:-0.5px}
  em{font-style:normal;color:#6f5fa8}
  .card{position:absolute;left:${P.cardX}px;top:${P.cardTop}px;width:${P.cardW}px;height:${P.H-P.cardTop+60}px;border-radius:${P.radius}px ${P.radius}px 0 0;overflow:hidden;background:#f6f2ec;
   box-shadow:0 0 0 2px #e0d8cc, 0 30px 80px rgba(31,27,46,.10)}
  .card img{display:block;width:${P.cardW}px;margin-top:${name.endsWith('share-card')?0:Math.round(20*P.cardW/960)}px}
  </style></head><body><div class="cap"><div>${cap}</div></div><div class="card"><img src="data:image/png;base64,${img}"></div></body></html>`);
  await p.evaluate(()=>document.fonts.ready); await p.waitForTimeout(500);
  await p.screenshot({path:`${OUT}/${name}.png`});
 }
 await b.close(); console.log('framed',preset,P.shots.length);
})();
