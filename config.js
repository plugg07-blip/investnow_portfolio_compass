/*
  YOUR PORTFOLIO COMPASS — ตั้งค่าก่อนใช้งานจริง
  แก้ไฟล์นี้ไฟล์เดียว ไม่ต้องแตะไฟล์อื่น

  ถ้าเว้น SUPABASE_URL ว่างไว้ แอปจะเข้า "โหมดตัวอย่าง"
  ใช้ข้อมูลสมมติในเครื่อง เหมาะสำหรับซ้อมและนำเสนอ
*/
window.COMPASS_CONFIG = {
  // 1) จาก Supabase › Project Settings › API
  SUPABASE_URL: 'https://ofbgkfgjuktvuskjvpnx.supabase.co',          // เช่น https://abcdxyz.supabase.co
  SUPABASE_ANON_KEY: 'sb_publishable_nApLEietupp7PTR9Tqr0vg_dBYcRQfO',     // คีย์ชื่อ anon public

  // 2) ลิงก์ Microsoft Forms แบบเติมคำตอบไว้ล่วงหน้า
  //    ในฟอร์มให้พิมพ์คำว่า __STAGE__ __DEVICE__ __DATA__ เป็นคำตอบตัวอย่าง
  //    แล้วคัดลอกลิงก์มาวางทั้งเส้น (ดูขั้นตอนใน README)
  //    เว้นว่างไว้ = ไม่แสดงขั้นตอนบันทึกลงฟอร์ม
  FORMS_PREFILL_URL: '',

  // 3) ลิงก์ของแอปบน GitHub Pages ใช้ทำ QR บนจอเวที
  PUBLIC_URL: 'https://plugg07-blip.github.io/investnow_portfolio_compass/',            // เช่น https://set-investors.github.io/compass/

  // ความถี่ในการดึงผลรวม (มิลลิวินาที)
  POLL_MS_PHONE: 15000,
  POLL_MS_SCREEN: 5000
};
