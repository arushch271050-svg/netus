// NetUs: ลบไฟล์ของออเดอร์แพ็กเกจปกติที่ครบ 30 วันหลังอนุมัติ และออเดอร์ที่ไม่ผ่านเกิน 30 วัน (พรีเมียมเก็บถาวร)
// ใช้คีย์ลับแบบใหม่ (secret NETUS_SB_KEY = sb_secret default2) แทน service_role เก่า — บังสั่งปิดคีย์เก่า 16 ธ.ค. 2026
import { createClient } from "jsr:@supabase/supabase-js@2";

Deno.serve(async (req) => {
  if (req.headers.get("x-cron-secret") !== Deno.env.get("NETUS_CRON_SECRET")) {
    return new Response("forbidden", { status: 403 });
  }
  const sb = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("NETUS_SB_KEY")!);
  const now = new Date().toISOString();
  const old = new Date(Date.now() - 30 * 864e5).toISOString();
  const { data: due, error } = await sb.from("orders").select("id")
    .is("purged_at", null)
    .or(`and(status.eq.approved,plan.eq.normal,expires_at.lt.${now}),and(status.eq.rejected,created_at.lt.${old})`);
  if (error) return new Response(error.message, { status: 500 });
  let files = 0;
  for (const o of due ?? []) {
    const dir = `orders/${o.id}`;
    const { data: list } = await sb.storage.from("media").list(dir, { limit: 1000 });
    const paths = (list ?? []).map((f) => `${dir}/${f.name}`);
    if (paths.length) {
      const { error: e } = await sb.storage.from("media").remove(paths);
      if (e) continue;
      files += paths.length;
    }
    await sb.from("orders").update({ purged_at: now }).eq("id", o.id);
  }
  return Response.json({ orders: due?.length ?? 0, files });
});
