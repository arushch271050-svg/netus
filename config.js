/* NetUs: ที่อยู่หลังบ้าน (Supabase) — คีย์นี้เป็นคีย์สาธารณะสำหรับหน้าเว็บ (publishable) */
window.NETUS={
  url:'https://quvpxjhajgfxvrzhyber.supabase.co',
  key:'sb_publishable_Mq-2ctKSus6g7aiF0KDjlA_dzOJChWr',
  /* ราคาแยกตามเทมเพลต (บาท) — ซินสั่ง 16 ธ.ค. · normal = 30 วัน, premium = ถาวร
     แก้ราคาตรงนี้ที่เดียว (หน้าร้าน+หน้าสั่งซื้อ+หลังบ้านใช้ร่วมกัน) · 0 = ยังไม่ตั้งราคา (ลูกค้าพิมพ์ 000) */
  price:{
    wish:  {normal:99, premium:199},
    gacha: {normal:129,premium:249},
    cinema:{normal:149,premium:299},
    ocean: {normal:179,premium:299},
    orbit: {normal:179,premium:299}
  },
  priceOf(tpl,plan){return Number(((this.price||{})[tpl]||{})[plan])||0}
};
