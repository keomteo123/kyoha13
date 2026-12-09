-- =========================================================
-- 1:1 채팅 테이블
-- Supabase 대시보드 → SQL Editor → 붙여넣고 Run (여러 번 해도 안전)
-- 규칙: 나와 상대방이 주고받은 메시지만 보이고, 내가 보낸 메시지만 쓸 수 있습니다.
-- =========================================================

create table if not exists public.direct_messages (
  id bigint generated always as identity primary key,
  sender_id uuid not null references auth.users(id) on delete cascade,
  receiver_id uuid not null references auth.users(id) on delete cascade,
  content text not null check (char_length(content) between 1 and 500),
  created_at timestamptz not null default now()
);

create index if not exists direct_messages_pair_idx
  on public.direct_messages (sender_id, receiver_id, created_at);

alter table public.direct_messages enable row level security;

drop policy if exists "dm_select" on public.direct_messages;
create policy "dm_select" on public.direct_messages
  for select to authenticated
  using (sender_id = auth.uid() or receiver_id = auth.uid());

drop policy if exists "dm_insert" on public.direct_messages;
create policy "dm_insert" on public.direct_messages
  for insert to authenticated
  with check (sender_id = auth.uid() and receiver_id <> auth.uid());
