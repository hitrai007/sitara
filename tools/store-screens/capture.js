// Captures real app screens from a Flutter web build of app/ at a fixed clock and saved profile.
// Usage: MOCKS=../../mocks node capture.js spec.json   (with the web build served on localhost:8765; see README.md)
// spec.json: [{out, persona, name, city:{name,lat,lon,tz}, iso (UTC clock), h (viewport height), people, actions:[{click:[x,y]}|{wheel:dy}|{resize:h}, run:ms]}]
const {chromium}=require('playwright');
const spec=JSON.parse(require('fs').readFileSync(process.argv[2])); require('fs').mkdirSync('raw',{recursive:true});
(async()=>{
 const b=await chromium.launch(process.env.HTTPS_PROXY?{proxy:{server:process.env.HTTPS_PROXY, bypass:'localhost,127.0.0.1'}}:{});
 for(const s of spec){
 const ctx=await b.newContext({viewport:{width:412,height:s.h||661},deviceScaleFactor:960/412, timezoneId:(s.city||{tz:'Europe/London'}).tz});
 const p=await ctx.newPage(); p.on('pageerror',e=>console.log('page error',s.out,String(e.stack||e).slice(0,600)));
 await p.clock.install({time:new Date(s.iso)});
 if(!s.noProfile){
 const nat=require(process.env.MOCKS+'/natal_'+s.persona+'.json');
 const prof={name:s.name, dob:nat.birth.date+'T00:00:00.000', timeMode:nat.birth.time_precision==='exact'?'exact':'unknown',
   time: nat.birth.time? (+nat.birth.time.slice(0,2))*60+(+nat.birth.time.slice(3)):null,
   birthPlace:nat.birth.place, currentPlace:s.city, moonSign:null, personaId:s.persona,
   notificationsAccepted:true, soundOn:false, people:s.people||[], getSitaraShown:s.people?s.people.map(x=>x.id):[]};
 await p.addInitScript(([pr])=>{localStorage.setItem('flutter.profile',JSON.stringify(JSON.stringify(pr)));
   localStorage.setItem('flutter.visits','5');localStorage.setItem('flutter.last_seen_ms',String(Date.now()-86400e3));localStorage.setItem('flutter.arc_hint_seen','true');localStorage.setItem('flutter.notify_asks','2');},[prof]);
 }
 await p.goto('http://localhost:8765/');
 await p.clock.runFor(6000); await p.waitForTimeout(5000);
 for(const a of s.actions||[]){
   if(a.wheel){await p.mouse.move(206,400); await p.mouse.wheel(0,a.wheel);}
   if(a.click){await p.mouse.click(a.click[0],a.click[1]);}
   if(a.resize){await p.setViewportSize({width:412,height:a.resize});}
   if(a.type){await p.keyboard.type(a.type);}
   await p.clock.runFor(a.run||1500); await p.waitForTimeout(a.wait||1200);
 }
 await p.screenshot({path:s.out}); console.log('ok',s.out);
 await ctx.close();
 }
 await b.close();
})();
