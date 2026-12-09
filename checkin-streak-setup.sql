-- =========================================================
-- 연속 출석 기능: profiles 표에 연속 출석일 칸 추가
-- Supabase 대시보드 → SQL Editor → 붙여넣고 Run (여러 번 해도 안전)
-- =========================================================

alter table public.profiles
  add column if not exists checkin_streak integer not null default 0;
