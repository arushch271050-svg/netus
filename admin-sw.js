/* Net1ove หลังบ้าน: รับแจ้งเตือนเด้ง (Web Push) แม้ปิดหน้าจอ — ไม่แคชหน้าเว็บ ไม่ดักการโหลดไฟล์ */
self.addEventListener('install',()=>self.skipWaiting());
self.addEventListener('activate',e=>e.waitUntil(self.clients.claim()));
self.addEventListener('push',e=>{
  let d={};try{d=e.data?e.data.json():{}}catch(err){d={body:e.data&&e.data.text()}}
  e.waitUntil(self.registration.showNotification(d.title||'Net1ove',{body:d.body||'',tag:d.tag||'net1ove',renotify:true,icon:'media/admin-icon-192.png',badge:'media/admin-icon-192.png',data:{url:'admin.html'}}));
});
self.addEventListener('notificationclick',e=>{
  e.notification.close();
  e.waitUntil((async()=>{const L=await self.clients.matchAll({type:'window',includeUncontrolled:true});
    for(const c of L){if(c.url.includes('admin.html')){await c.focus();c.postMessage('reload');return}}
    await self.clients.openWindow(new URL('admin.html',self.registration.scope).href)})());
});
