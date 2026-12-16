// Stable per-origin storage. Neither the game version nor the URL query belongs in these keys.
window.MiniAirportVault = (() => {
  const name = 'mini-airport-saves', prefix = name + ':pending:';
  const slots = new Map(), recent = new Map();
  let db, chain = Promise.resolve();
  let manualStamp = 0, manualState = 0;
  const deleted = name + ':deleted:';
  function isDeleted(slot) {
    try { return localStorage.getItem(deleted+slot)==='1'; } catch { return false; }
  }
  function erase(slot) {
    if(!/^airport_(?:v3|[0-9]+)\.save$/.test(slot))return false;
    try {
      localStorage.setItem(deleted+slot,'1');
      localStorage.removeItem(prefix+slot);
    } catch(e) {report(e);return false;}
    slots.delete(slot);
    recent.delete(slot);
    chain=chain.then(()=>new Promise((resolve,reject)=>{
      const tx=db.transaction('revisions','readwrite');
      tx.objectStore('revisions').delete(IDBKeyRange.bound([slot,0],[slot,Number.MAX_SAFE_INTEGER]));
      tx.oncomplete=resolve;
      tx.onabort=()=>reject(tx.error);
    })).catch(report);
    return true;
  }
  const valid = row => row && /^airport_(?:v3|[0-9]+)\.save$/.test(row.slot) &&
    Number.isSafeInteger(row.at) && typeof row.data === 'string' && row.data.length > 20;
  function retain(row) {
    if (!valid(row)) return;
    const list = recent.get(row.slot) || [];
    if (!list.some(r => r.at === row.at)) list.push(row);
    list.sort((a,b) => b.at-a.at);
    slots.set(row.slot,list[0]);
    recent.set(row.slot,list.slice(0,16));
  }
  function report(error) {
    console.warn('Save vault', error);
    if (document.getElementById('save-warning')) return;
    const el = document.createElement('button');
    el.id='save-warning';
    el.textContent='存档备份异常，点击下载本机备份';
    el.style.cssText='position:fixed;top:12%;left:50%;transform:translateX(-50%);background:#ae462d;color:white;padding:10px;border:0;border-radius:20px;z-index:200';
    el.onclick=download;
    document.body.append(el);
  }
  function persist(row) {
    const key=prefix+row.slot;
    try { localStorage.setItem(key, JSON.stringify(row)); } catch(e) { if(!db) report(e); }
    chain=chain.then(()=>new Promise((resolve,reject)=>{
      if(!db) return reject(Error('IndexedDB unavailable'));
      const tx=db.transaction('revisions','readwrite');
      const table=tx.objectStore('revisions');
      table.put(row);
      const lookup=table.index('slot').getAllKeys(row.slot);
      lookup.onsuccess=()=>{for(const id of lookup.result.slice(0,-16))table.delete(id)};
      tx.oncomplete=()=>{
        if(row.at===manualStamp)manualState=1;
        try { if (JSON.parse(localStorage.getItem(key))?.at===row.at) localStorage.removeItem(key); } catch {}
        resolve();
      };
      tx.onabort=()=>reject(tx.error);
    })).catch(e=>{
      if(row.at===manualStamp)manualState=-1;
      report(e);
    });
  }
  const ready=(async()=>{
    try {
      const rows=await new Promise((resolve,reject)=>{
        const req=indexedDB.open(name,1);
        req.onupgradeneeded=()=>req.result.createObjectStore('revisions',{keyPath:['slot','at']}).createIndex('slot','slot');
        req.onblocked=()=>reject(Error('database blocked'));
        req.onerror=()=>reject(req.error);
        req.onsuccess=()=>{
          db=req.result;
          db.onversionchange=()=>db.close();
          const read=db.transaction('revisions').objectStore('revisions').getAll();
          read.onerror=()=>reject(read.error);
          read.onsuccess=()=>resolve(read.result);
        };
      });
      for(const row of rows)if(!isDeleted(row.slot))retain(row);
      for(const slot of new Set(rows.map(row=>row.slot).filter(isDeleted)))erase(slot);
    } catch(e) { report(e); }
    try {
      for(const key of Object.keys(localStorage).filter(k=>k.startsWith(prefix))) {
        const row=JSON.parse(localStorage.getItem(key));
        if(valid(row)&&!isDeleted(row.slot)){retain(row);persist(row);}
      }
    } catch(e) { report(e); }
  })();
  function download(){
    const url=URL.createObjectURL(new Blob([JSON.stringify({version:1,revisions:[...recent.values()].flat()})],{type:'application/json'}));
    const a=document.createElement('a');
    a.href=url;a.download='MiniAirport-'+new Date().toISOString().slice(0,10)+'.json';a.click();
    setTimeout(()=>URL.revokeObjectURL(url),10000);
  }
  return {ready,download,report,erase,isDeleted,
    heads:()=>JSON.stringify([...slots.values()]),
    versions:()=>JSON.stringify([...recent.values()].flatMap(list=>list.slice(1)).sort((a,b)=>b.at-a.at)),
    saveState:()=>manualState,
    putFile(slot,at,data,manual=false){
      if(isDeleted(slot)){manualState=-1;return report(Error('Deleted save'));}
      const row={slot,at:Number(at),data};
      if(manual){manualStamp=row.at;manualState=0;}
      if(!valid(row))return report(Error('invalid save'));
      if(slots.get(slot)?.data===data)return;
      retain(row);persist(row);
    }
  };
})();
