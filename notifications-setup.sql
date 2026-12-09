-- =========================================================
-- 알림 기능 테이블 (사람 → 사람, 선생님·관리자는 전체에게도)
-- Supabase 대시보드 → SQL Editor → 붙여넣고 Run (여러 번 해도 안전)
-- =========================================================

-- 1) 알림 본문. receiver_id 가 null 이면 "전체 알림"
create table if not exists public.notifications (
  id          bigint generated always as identity primary key,
  sender_id   uuid not null references auth.users(id) on delete cascade,
  receiver_id uuid references auth.users(id) on delete cascade,
  title       text not null check (char_length(title) between 1 and 40),
  content     text not null check (char_length(content) between 1 and 300),
  created_at  timestamptz not null default now()
);

create index if not exists notifications_receiver_idx on public.notifications (receiver_id, created_at desc);

-- 2) 읽음 표시 (사람마다 따로 기록)
create table if not exists public.notification_reads (
  user_id         uuid not null references auth.users(id) on delete cascade,
  notification_id bigint not null references public.notifications(id) on delete cascade,
  read_at         timestamptz not null default now(),
  primary key (user_id, notification_id)
);

alter table public.notifications enable row level security;
alter table public.notification_reads enable row level security;

-- 보기: 나에게 온 알림, 전체 알림, 내가 보낸 알림
drop policy if exists "notif_select" on public.notifications;
create policy "notif_select" on public.notifications
  for select to authenticated
  using (receiver_id = auth.uid() or receiver_id is null or sender_id = auth.uid());

-- 보내기: 한 사람에게는 누구나(자기 자신 제외), 전체 알림은 선생님·관리자만
drop policy if exists "notif_insert" on public.notifications;
create policy "notif_insert" on public.notifications
  for insert to authenticated
  with check (
    sender_id = auth.uid()
    and (
      (receiver_id is not null and receiver_id <> auth.uid())
      or (receiver_id is null and exists (
        select 1 from public.profiles p
        where p.id = auth.uid() and p.role in ('admin','teacher')
      ))
    )
  );

-- 지우기: 내가 보낸 알림만
drop policy if exists "notif_delete_own" on public.notifications;
create policy "notif_delete_own" on public.notifications
  for delete to authenticated
  using (sender_id = auth.uid());

-- 읽음 표시: 내 기록만 보고, 쓰고, 지웁니다
drop policy if exists "notif_reads_select" on public.notification_reads;
drop policy if exists "notif_reads_insert" on public.notification_reads;
create policy "notif_reads_select" on public.notification_reads
  for select to authenticated using (user_id = auth.uid());
create policy "notif_reads_insert" on public.notification_reads
  for insert to authenticated with check (user_id = auth.uid());
