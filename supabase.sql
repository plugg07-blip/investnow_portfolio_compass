-- YOUR PORTFOLIO COMPASS — ตั้งค่าฐานข้อมูล Supabase
-- วิธีใช้: Supabase › SQL Editor › New query › วางทั้งไฟล์ › Run

-- 1) ตารางเก็บการเล่น หนึ่งแถวต่อหนึ่งเครื่องต่อหนึ่งช่วง
--    device_id เป็นรหัสสุ่มที่เครื่องผู้เล่นสร้างเอง ไม่ผูกกับตัวบุคคล
create table if not exists public.plays (
  device_id  uuid        not null,
  stage      text        not null check (stage in ('vote','learn','quiz','plan')),
  payload    jsonb       not null,
  updated_at timestamptz not null default now(),
  primary key (device_id, stage)
);

-- ถ้าเคยสร้างตารางไว้แล้ว: อนุญาต stage 'learn' (Quiz ความรู้ Step 2) เพิ่ม
alter table public.plays drop constraint if exists plays_stage_check;
alter table public.plays add constraint plays_stage_check check (stage in ('vote','learn','quiz','plan'));

-- 2) ปิดการเข้าถึงตารางโดยตรงทั้งหมด
--    ไม่มี policy ใด ๆ = คนทั่วไปอ่านหรือเขียนตารางตรง ๆ ไม่ได้
alter table public.plays enable row level security;

-- 3) ช่องทางเดียวที่เขียนได้: ส่งผลการเล่น (เล่นซ้ำจะทับของเดิม ไม่นับซ้ำ)
create or replace function public.submit_play(p_device uuid, p_stage text, p_payload jsonb)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_stage not in ('vote','learn','quiz','plan') then
    raise exception 'invalid stage';
  end if;
  if pg_column_size(p_payload) > 4000 then
    raise exception 'payload too large';
  end if;
  insert into public.plays (device_id, stage, payload, updated_at)
  values (p_device, p_stage, p_payload, now())
  on conflict (device_id, stage)
  do update set payload = excluded.payload, updated_at = now();
end;
$$;

-- 4) ช่องทางเดียวที่อ่านได้: ตัวเลขรวมของทั้งห้อง ไม่มีข้อมูลรายคน
create or replace function public.get_results()
returns jsonb
language sql
security definer
stable
set search_path = public
as $$
  with
  v as (select device_id, payload from plays where stage = 'vote'),
  q as (select payload from plays where stage = 'quiz'),
  pl as (select device_id, payload from plays where stage = 'plan'),
  pli as (
    select pl.device_id, x->>'product' as product, x->>'when' as wh
    from pl, jsonb_array_elements(pl.payload->'items') x
  )
  select jsonb_build_object(
    'learn_n', (select count(*) from plays where stage = 'learn'),
    'learn_ok', coalesce((select jsonb_agg(c order by i) from (
                select i, count(*) filter (where (payload->'correct'->>i)::boolean) c
                from plays, generate_series(0, 7) i where stage = 'learn' group by i) t), '[0,0,0,0,0,0,0,0]'::jsonb),
    'vote_n', (select count(*) from v),
    'vote',   coalesce((select jsonb_object_agg(k, c) from (
                select jsonb_array_elements_text(payload->'products') k, count(*) c from v group by 1) t), '{}'::jsonb),
    'aware',  coalesce((select jsonb_object_agg(k, c) from (
                select jsonb_array_elements_text(coalesce(payload->'aware','[]'::jsonb)) k, count(*) c from v group by 1) t), '{}'::jsonb),
    'quiz_n', (select count(*) from q),
    'quiz',   coalesce((select jsonb_object_agg(k, c) from (
                select jsonb_array_elements_text(payload->'picks') k, count(*) c from q group by 1) t), '{}'::jsonb),
    'plan_n', (select count(*) from pl),
    'plan',   coalesce((select jsonb_object_agg(product, c) from (
                select product, count(*) c from pli group by 1) t), '{}'::jsonb),
    'plan_items', (select count(*) from pli),
    'plan_new', (select count(*) from pli where not exists (
                select 1 from v where v.device_id = pli.device_id and v.payload->'products' ? pli.product)),
    'plan_new_people', (select count(distinct pli.device_id) from pli where not exists (
                select 1 from v where v.device_id = pli.device_id and v.payload->'products' ? pli.product)),
    'when',   coalesce((select jsonb_object_agg(wh, c) from (
                select wh, count(*) c from pli group by 1) t), '{}'::jsonb)
  );
$$;

-- 5) เปิดให้ผู้เล่นทั่วไป (anon) เรียกได้เฉพาะสองฟังก์ชันนี้
revoke all on function public.submit_play(uuid, text, jsonb) from public;
revoke all on function public.get_results() from public;
grant execute on function public.submit_play(uuid, text, jsonb) to anon;
grant execute on function public.get_results() to anon;

-- ดูข้อมูลดิบหลังงาน (รันใน SQL Editor ของเจ้าของโปรเจกต์เท่านั้น):
-- select stage, payload, updated_at from public.plays order by updated_at;
-- ล้างข้อมูลหลังซ้อม:
-- truncate public.plays;

-- ============================================================
-- 6) หน้า Admin (admin.html) — ดูสถิติละเอียดและดาวน์โหลด CSV
--    ข้อมูลที่ได้ไม่ระบุตัวตน: รหัสเครื่องสุ่ม + คำตอบ + เวลา เท่านั้น
--    ต้องใส่รหัส Admin ถึงจะอ่านได้ — เปลี่ยน 'CHANGE-ME-1234' เป็นรหัสของทีมก่อน Run
-- ============================================================
create table if not exists public.admin_key (k text not null);
alter table public.admin_key enable row level security;   -- ไม่มี policy = ไม่มีใครอ่านตรง ๆ ได้
delete from public.admin_key;
insert into public.admin_key (k) values ('CHANGE-ME-1234');

create or replace function public.get_admin_data(p_key text)
returns jsonb
language plpgsql
security definer
stable
set search_path = public
as $$
begin
  if not exists (select 1 from admin_key where k = p_key) then
    raise exception 'unauthorized';
  end if;
  return coalesce((select jsonb_agg(jsonb_build_object(
            'device_id', device_id, 'stage', stage, 'payload', payload, 'updated_at', updated_at)
            order by updated_at) from plays), '[]'::jsonb);
end;
$$;
revoke all on function public.get_admin_data(text) from public;
grant execute on function public.get_admin_data(text) to anon;
