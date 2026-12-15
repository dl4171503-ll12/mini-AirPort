const manifest=/*MANIFEST*/, embedded=/*BUNDLE*/;
const boot=document.createElement('div');
boot.id='boot';
boot.innerHTML='<img width="92" height="92"><div style="margin:22px 0 14px;width:min(260px,62vw);height:6px;background:#dddcd3;border-radius:5px;overflow:hidden"><div id="progress" style="height:100%;width:0;background:#df6144"></div></div><output style="font:500 15px system-ui;font-variant-numeric:tabular-nums">0%</output><button hidden style="margin-top:16px;padding:10px 22px;border-radius:20px;border:none;background:#23374b;color:white">重新加载</button>';
boot.style.cssText='position:fixed;inset:0;background:#f5f3e9;display:flex;align-items:center;justify-content:center;flex-direction:column;z-index:100;color:#23374b';
document.body.append(boot);
boot.querySelector('img').src=document.querySelector('#status-splash').src;
const meter=boot.querySelector('output');
const retry=boot.querySelector('button');
retry.onclick=()=>location.reload();
function showProblem(err){
 console.error(err);
 meter.textContent=String(err).includes('WebGL')?'需要 WebGL 2':'加载中断，已保留下载进度';
 retry.hidden=false;
}
async function prepareGame(){
 const offline=location.protocol==='file:';
 const original=window.fetch.bind(window);
 if(!window.DecompressionStream) {
   if(offline)throw Error('DecompressionStream');
   await new Promise((resolve,reject)=>{const s=document.createElement('script');s.src='game.js';s.onload=resolve;s.onerror=reject;document.head.append(s)});
   boot.remove();return;
 }
 let cache;
 try{if(!offline)cache=await caches.open('mini-airport-v1')}catch{}
 const blocks=Object.values(manifest).flat();
 const total=blocks.reduce((v,x)=>v+x[1],0);
 let count=0,received=0;
 const result=new Map();
 const sha=async bytes=>Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',bytes)),x=>x.toString(16).padStart(2,'0')).join('');
 const report=()=>{
   const percent=Math.floor(received/total*100);
   document.getElementById('progress').style.width=percent+'%';
   meter.textContent=percent===100?'正在启动…':percent+'%  ·  '+(received/1048576).toFixed(1)+' / '+(total/1048576).toFixed(1)+' MB';
 };
 async function read(key,size){
   if(embedded[key])return Uint8Array.from(atob(embedded[key]),c=>c.charCodeAt(0));
   const url=key+'.bin';
   if(cache)try{
     const old=await cache.match(url);
     if(old){const a=new Uint8Array(await old.arrayBuffer());if(await sha(a)===key)return a;}
   }catch{}
   for(let n=0;n<4;n++){
     const controller=new AbortController();
     const timer=setTimeout(()=>controller.abort(),25000+n*12000);
     try{
       const r=await original(url+(n?'?retry='+n:''),{signal:controller.signal});
       if(!r.ok)throw Error(r.status);
       const a=new Uint8Array(await r.arrayBuffer());
       if(a.length!==size||await sha(a)!==key)throw Error('checksum');
       if(cache)try{await cache.put(url,new Response(a))}catch{}
       return a;
     }catch(err){if(n===3)throw err}finally{clearTimeout(timer)}
   }
 }
 async function worker(){
   while(count<blocks.length){
     const [key,size]=blocks[count++];
     const a=await read(key,size);
     result.set(key,a);received+=size;report();
   }
 }
 await Promise.all(Array.from({length:5},worker));
 const files={};
 for(const [name,list] of Object.entries(manifest)){
   const packed=new Blob(list.map(([key])=>result.get(key)));
   const stream=packed.stream().pipeThrough(new DecompressionStream('gzip'));
   files[name]=new Blob([await new Response(stream).arrayBuffer()],{type:name.endsWith('wasm')?'application/wasm':name.endsWith('.js')?'text/javascript':'application/octet-stream'});
 }
 window.fetch=(url,opts)=>{
   const path=typeof url==='string'?url.split('/').pop():'';
   if(files[path])return Promise.resolve(new Response(files[path]));
   return original(url,opts);
 };
 const script=document.createElement('script');
 let engine=await files['game.js'].text();
 if(offline) {
   for(const f of ['game.audio.worklet.js','game.audio.position.worklet.js']){
     const blob=URL.createObjectURL(files[f]);
     engine=engine.split("`"+"${loadPath}"+f.slice(4)+"`").join(JSON.stringify(blob));
   }
 }
 script.textContent=engine;
 document.head.append(script);
 setTimeout(()=>{if(boot.isConnected)retry.hidden=false},25000);
}

