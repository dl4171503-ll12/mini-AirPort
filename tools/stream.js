const manifest=/*MANIFEST*/, embedded=/*BUNDLE*/;
const gameCanvas=document.getElementById('canvas');
if(gameCanvas){
  gameCanvas.tabIndex=0;
  gameCanvas.style.touchAction='none';
  gameCanvas.addEventListener('pointerdown',()=>gameCanvas.focus({preventScroll:true}),true);
  gameCanvas.addEventListener('keydown',e=>{
    if(['ArrowLeft','ArrowRight','ArrowUp','ArrowDown','Space'].includes(e.code))e.preventDefault();
  });
}
// Keep one canvas through orientation changes. Resize its buffer only after layout settles.
function configureTouchCanvas(config) {
 if (!navigator.maxTouchPoints) return;
 config.canvasResizePolicy=0;
 const canvas=gameCanvas;
 canvas.style.cssText+=';width:100vw;height:100vh;touch-action:none';
 let timer;
 const cancel=()=>window.miniAirportCancel?.();
 const resize=()=>{
   const w=innerWidth,h=innerHeight;
   if(w<2 || h<2) return;
   const scale=Math.min(devicePixelRatio||1,1.5,1440/Math.max(w,h),Math.sqrt(1250000/(w*h)));
   const width=Math.round(w*scale),height=Math.round(h*scale);
   if(canvas.width!==width) canvas.width=width;
   if(canvas.height!==height) canvas.height=height;
 };
 const settle=()=>{
   cancel();
   clearTimeout(timer);
   timer=setTimeout(resize,180);
 };
 resize();
 window.addEventListener('resize',settle);
 window.addEventListener('orientationchange',settle);
 window.addEventListener('pageshow',settle);
 document.addEventListener('visibilitychange',settle);
 canvas.addEventListener('touchcancel',cancel,true);
}
const boot=document.createElement('div');
boot.id='boot';
boot.innerHTML='<img width="92" height="92" alt=""><div id="loading-message" role="status" aria-live="polite" style="font:500 17px system-ui,sans-serif;letter-spacing:.04em;margin-top:18px">资源正在加载，请稍后</div><div style="margin:14px 0 10px;width:min(260px,62vw);height:6px;background:#dddcd3;border-radius:5px;overflow:hidden"><div id="progress" style="height:100%;width:0;background:#df6144"></div></div><output style="font:500 15px system-ui;font-variant-numeric:tabular-nums">0%</output><button hidden style="margin-top:16px;padding:10px 22px;border-radius:20px;border:none;background:#23374b;color:white">重新加载</button>';
boot.style.cssText='position:fixed;inset:0;background:#f5f3e9;display:flex;align-items:center;justify-content:center;flex-direction:column;z-index:100;color:#23374b';
document.body.append(boot);
boot.querySelector('img').src=document.querySelector('#status-splash').src;
const message=boot.querySelector("#loading-message");
let lastChunk=Date.now(), preparing=true, retrying=false;
const slowTimer=setInterval(()=>{
 if(!boot.isConnected||!preparing){clearInterval(slowTimer);return}
 if(Date.now()-lastChunk>11000)message.textContent=retrying?"网络较慢，正在重试…":"网络较慢，仍在下载资源…";
},1000);
const meter=boot.querySelector('output');
const retry=boot.querySelector('button');
retry.onclick=()=>location.reload();
function showProblem(err){
 console.error(err);
 preparing=false;
 message.textContent='暂时无法启动游戏';
 meter.textContent=String(err).includes('WebGL')?'需要 WebGL 2':'加载中断，已保留下载进度';
 retry.hidden=false;
}
async function prepareGame(){
 const offline=location.protocol==='file:';
 const original=window.fetch.bind(window);
 if(!window.DecompressionStream) {
   if(offline)throw Error('DecompressionStream');
   await new Promise((resolve,reject)=>{const s=document.createElement('script');s.src='game.js';s.onload=resolve;s.onerror=reject;document.head.append(s)});
   message.textContent="资源正在加载，请稍后";meter.textContent="";return;
 }
 let cache;
 try{if(!offline)cache=await caches.open('mini-airport-v1')}catch{}
 const blocks=Object.values(manifest).flat();
 const total=blocks.reduce((v,x)=>v+x[1],0);
 let count=0,received=0;
 const result=new Map();
 const sha=async bytes=>Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',bytes)),x=>x.toString(16).padStart(2,'0')).join('');
 const report=()=>{
   lastChunk=Date.now();retrying=false;
   const percent=Math.floor(received/total*100);
   preparing=percent<100;
   message.textContent=preparing?"资源正在加载，请稍后":"资源加载完成，正在启动游戏…";
   document.getElementById('progress').style.width=percent+'%';
   meter.textContent=percent===100?'100%':percent+'%  ·  '+(received/1048576).toFixed(1)+' / '+(total/1048576).toFixed(1)+' MB';
 };
 const expected=/*HASHES*/;
 let loadFile;
 const fromDisk=new Promise(resolve=>loadFile=resolve);
 if(!offline){
   const picker=document.createElement('input');
   picker.type='file';picker.accept='.html';picker.hidden=true;
   const choose=document.createElement('button');
   choose.textContent='载入离线网页';
   choose.style.cssText='margin-top:14px;color:#23374b;background:transparent;border:none;text-decoration:underline;cursor:pointer;padding:9px';
   choose.onclick=()=>picker.click();
   setTimeout(()=>{if(boot.isConnected)boot.append(choose,picker)},14000);
   picker.onchange=async()=>{
     const file=picker.files[0];if(!file)return;
     try{
       if(file.size>24000000)throw Error('size');
       const raw=await file.text();
       const start=raw.indexOf(', embedded={');
       if(start<0)throw Error('format');
       const data=JSON.parse(raw.slice(start+11,raw.indexOf('};',start)+1));
       const imported=JSON.parse(raw.split('const manifest=')[1].split(', embedded=')[0]);
       const local={};
       for(const name of Object.keys(expected)){
         const blob=new Blob(imported[name].map(([key])=>Uint8Array.from(atob(data[key]),c=>c.charCodeAt(0))));
         const stream=blob.stream().pipeThrough(new DecompressionStream('gzip'));
         const plain=await new Response(stream).arrayBuffer();
         if(await sha(plain)!==expected[name])throw Error('version');
         local[name]=plain;
       }
       received=total;report();choose.remove();loadFile(local);
       retry.hidden=true;
     } catch {choose.textContent='请选择当前版本的 MiniAirport-Offline.html';picker.value=''}
   };
 }
 async function read(key,size){
   if(embedded[key])return Uint8Array.from(atob(embedded[key]),c=>c.charCodeAt(0));
   const url=key+'.bin';
   if(cache)try{
     const old=await cache.match(url);
     if(old){const a=new Uint8Array(await old.arrayBuffer());if(await sha(a)===key)return a;}
   }catch{}
   for(let n=0;n<4;n++){
     const controller=new AbortController();
     const timer=setTimeout(()=>controller.abort(),55000+n*20000);
     try{
       const r=await original(url+(n?'?retry='+n:''),{signal:controller.signal});
       if(!r.ok)throw Error(r.status);
       const a=new Uint8Array(await r.arrayBuffer());
       if(a.length!==size||await sha(a)!==key)throw Error('checksum');
       if(cache)try{await cache.put(url,new Response(a))}catch{}
       return a;
     }catch(err){retrying=true;if(n===3)throw err}finally{clearTimeout(timer)}
   }
 }
 async function worker(){
   while(count<blocks.length){
     const [key,size]=blocks[count++];
     const a=await read(key,size);
     if(!preparing)return;
     result.set(key,a);received+=size;report();
   }
 }
 const importedFiles=await Promise.race([Promise.all(Array.from({length:4},worker)).then(()=>null).catch(err=>{showProblem(err);return fromDisk}),fromDisk]);
 preparing=false;
 const files={};
 for(const [name,list] of Object.entries(manifest)){
   let plain=importedFiles?.[name];
   if(!plain){
     const packed=new Blob(list.map(([key])=>result.get(key)));
     for(const [key] of list)result.delete(key);
     const stream=packed.stream().pipeThrough(new DecompressionStream('gzip'));
     plain=await new Response(stream).arrayBuffer();
   }
   files[name]=new Blob([plain],{type:name.endsWith('wasm')?'application/wasm':name.endsWith('.js')?'text/javascript':'application/octet-stream'});
 }
 window.fetch=(url,opts)=>{
   const path=typeof url==='string'?url.split('/').pop():'';
   if(files[path])return Promise.resolve(new Response(files[path]));
   return original(url,opts);
 };
 const script=document.createElement('script');
 let engine=await files['game.js'].text();
 // Keep the engine's input scaling and render size on the same pixel ratio.
 engine=engine.replace('GodotDisplayScreen.hidpi?window.devicePixelRatio||1:1',
   'GodotDisplayScreen.hidpi?Math.min(window.devicePixelRatio||1,Math.max(1,1920/Math.max(innerWidth,innerHeight))):1');
 const surface=document.getElementById('canvas');
 surface.tabIndex=0;
 surface.addEventListener('pointerdown',()=>surface.focus({preventScroll:true}));
 surface.addEventListener('keydown',e=>{
   if(e.key.startsWith('Arrow')&&!e.altKey&&!e.ctrlKey&&!e.metaKey)e.preventDefault();
 });
 if(offline) {
   engine=engine.split("navigator.serviceWorker.getRegistration()").join("Promise.resolve(undefined)");
   for(const f of ['game.audio.worklet.js','game.audio.position.worklet.js']){
     const blob='data:text/javascript;base64,'+btoa(String.fromCharCode(...new Uint8Array(await files[f].arrayBuffer())));
     engine=engine.split("`"+"${loadPath}"+f.slice(4)+"`").join(JSON.stringify(blob));
   }
 }
 result.clear();
 window.miniAirportBootDone=()=>{
   for(const name of Object.keys(files))if(!name.includes('worklet'))delete files[name];
   script.remove();
   script.textContent='';
   delete window.miniAirportBootDone;
 };
 script.textContent=engine;
 engine='';
 document.head.append(script);
 setTimeout(()=>{if(boot.isConnected)retry.hidden=false},25000);
}

