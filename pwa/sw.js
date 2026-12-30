const CACHE='ainak-pwa-shell-v3';
const SHELL=['/pwa/','/pwa/index.html','/pwa/app.css','/pwa/full-parity.css','/pwa/app.js','/pwa/manifest.webmanifest','/pwa/icon.svg','/pwa/icon-192.png','/pwa/icon-512.png','/pwa/ainak-logo.jpg'];
self.addEventListener('install',event=>event.waitUntil(caches.open(CACHE).then(c=>c.addAll(SHELL)).then(()=>self.skipWaiting())));
self.addEventListener('activate',event=>event.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k.startsWith('ainak-pwa-')&&k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',event=>{
  const u=new URL(event.request.url);
  if(event.request.method!=='GET'||u.origin!==self.location.origin||!u.pathname.startsWith('/pwa/'))return;
  if(event.request.mode==='navigate'){
    event.respondWith(fetch(event.request).then(r=>{const copy=r.clone();caches.open(CACHE).then(c=>c.put('/pwa/index.html',copy));return r}).catch(()=>caches.match('/pwa/index.html')));
  }else{
    event.respondWith(caches.match(event.request).then(hit=>hit||fetch(event.request).then(r=>{if(r.ok)caches.open(CACHE).then(c=>c.put(event.request,r.clone()));return r})));
  }
});
