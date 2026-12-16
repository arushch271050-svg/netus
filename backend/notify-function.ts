// Net1ove: ส่งแจ้งเตือนเด้งเข้ามือถือของร้าน (Web Push) เมื่อมีออเดอร์/สลิป/ข้อความใหม่จากลูกค้า (ซินสั่ง 15 ธ.ค.)
// ใช้คีย์ลับแบบใหม่ (secret NETUS_SB_KEY = sb_secret default2) แทน service_role เก่า — บังสั่งปิดคีย์เก่า 16 ธ.ค. 2026
// เรียกได้ 2 ทาง: จาก trigger ในฐานข้อมูล (header x-cron-secret) หรือปุ่ม "ทดสอบแจ้งเตือน" ในหลังบ้าน (JWT ของร้าน)
import { createClient } from "jsr:@supabase/supabase-js@2";
import webpush from "npm:web-push@3.6.7";

const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type" };

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  // คีย์สาธารณะ (ไม่ลับ) ให้หลังบ้านใช้ตอนเปิดแจ้งเตือน
  if (req.method === "GET") return Response.json({ key: Deno.env.get("VAPID_PUBLIC") || "" }, { headers: cors });
  const sb = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("NETUS_SB_KEY")!);
  let ok = req.headers.get("x-cron-secret") === Deno.env.get("NETUS_CRON_SECRET");
  if (!ok) {
    const jwt = (req.headers.get("authorization") || "").replace(/^Bearer\s+/i, "");
    if (jwt) { const { data } = await sb.auth.getUser(jwt); ok = !!data?.user; }
  }
  if (!ok) return new Response("forbidden", { status: 403, headers: cors });

  const b = await req.json().catch(() => ({}));
  const payload = JSON.stringify({
    title: String(b.title || "Net1ove").slice(0, 80),
    body: String(b.body || "").slice(0, 180),
    tag: String(b.tag || "net1ove"),
  });
  webpush.setVapidDetails(Deno.env.get("VAPID_SUBJECT")!, Deno.env.get("VAPID_PUBLIC")!, Deno.env.get("VAPID_PRIVATE")!);
  const { data: subs } = await sb.from("push_subs").select("endpoint,p256dh,auth");
  let sent = 0, gone = 0;
  await Promise.all((subs ?? []).map(async (s) => {
    try {
      await webpush.sendNotification({ endpoint: s.endpoint, keys: { p256dh: s.p256dh, auth: s.auth } }, payload, { TTL: 86400, urgency: "high" });
      sent++;
    } catch (e) {
      const code = (e as { statusCode?: number }).statusCode;
      if (code === 404 || code === 410) { await sb.from("push_subs").delete().eq("endpoint", s.endpoint); gone++; }
    }
  }));
  return Response.json({ sent, gone }, { headers: cors });
});
