const SHELL="tonow-shell-v2";
const FILES=["./","index.html","manifest.json","icons/icon.svg","icons/icon-192.png","icons/icon-512.png","icons/icon-maskable-512.png","icons/icon-180.png"];
self.addEventListener("install",e=>{e.waitUntil(caches.open(SHELL).then(c=>Promise.all(FILES.map(u=>c.add(u).catch(()=>{})))).then(()=>self.skipWaiting()))});
self.addEventListener("activate",e=>{e.waitUntil(caches.keys().then(ks=>Promise.all(ks.filter(k=>k!==SHELL&&k!=="tonow-data").map(k=>caches.delete(k)))).then(()=>self.clients.claim()))});
self.addEventListener("fetch",e=>{
 const req=e.request;if(req.method!=="GET")return;
 const url=new URL(req.url);if(url.origin!==location.origin)return;
 if(url.pathname.endsWith("/data/tonow.json")){
  // network first so data is fresh; fall back to the last copy when offline
  e.respondWith(fetch(req).then(r=>{const cp=r.clone();caches.open("tonow-data").then(c=>c.put("data",cp));return r}).catch(()=>caches.open("tonow-data").then(c=>c.match("data")).then(r=>r||new Response("{}",{status:503}))));
  return}
 // network first so page updates reach installed copies; cache is the offline fallback
 e.respondWith(fetch(req).then(r=>{if(r&&r.ok){const cp=r.clone();caches.open(SHELL).then(c=>c.put(req,cp))}return r}).catch(()=>caches.match(req,{ignoreSearch:true})));
});
