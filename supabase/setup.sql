-- =====================================================================
-- 여행 AI 비서 · 문의하기 테이블 설정
-- Supabase 대시보드 → SQL Editor 에 통째로 붙여넣고 Run.
-- 여러 번 실행해도 안전하도록 작성했습니다.
--
-- 권한 정리
--   · 누구나(로그인 없이): 문의 "등록"만 가능. 읽기·수정·삭제 불가
--   · 관리자(admins 표에 이메일이 등록된 로그인 계정): 읽기·처리 표시·삭제
-- =====================================================================

-- 1) 문의 테이블
create table if not exists public.inquiries (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  category    text not null default '기타'
              check (category in ('오류 신고', '기능 제안', '기타')),
  message     text not null check (char_length(message) between 5 and 1000),
  contact     text check (contact is null or char_length(contact) <= 100),
  page        text check (page is null or char_length(page) <= 20),
  user_agent  text check (user_agent is null or char_length(user_agent) <= 300),
  status      text not null default 'new' check (status in ('new', 'done'))
);
create index if not exists inquiries_created_at_idx on public.inquiries (created_at desc);
alter table public.inquiries enable row level security;

-- 2) 관리자 명단 (API로는 아무도 못 읽음 — 정책 없음)
create table if not exists public.admins (
  email text primary key
);
alter table public.admins enable row level security;
revoke all on public.admins from anon, authenticated;

-- 3) 지금 로그인한 계정이 관리자인지 확인하는 함수
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.admins
    where lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );
$$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to authenticated;

-- 4) 접근 권한
revoke all on public.inquiries from anon, authenticated;
grant insert on public.inquiries to anon, authenticated;
grant select, update, delete on public.inquiries to authenticated;

drop policy if exists "누구나 문의 등록" on public.inquiries;
create policy "누구나 문의 등록" on public.inquiries
  for insert to anon, authenticated
  with check (status = 'new');

drop policy if exists "관리자만 조회" on public.inquiries;
create policy "관리자만 조회" on public.inquiries
  for select to authenticated
  using (public.is_admin());

drop policy if exists "관리자만 처리 표시" on public.inquiries;
create policy "관리자만 처리 표시" on public.inquiries
  for update to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "관리자만 삭제" on public.inquiries;
create policy "관리자만 삭제" on public.inquiries
  for delete to authenticated
  using (public.is_admin());

-- 5) 관리자 이메일 등록 — 아래 따옴표 안을 본인 관리자 이메일로 바꾼 뒤 실행하세요.
--    (Authentication → Users 에서 같은 이메일로 계정을 만들어 두어야 로그인됩니다)
insert into public.admins (email) values ('관리자이메일@example.com')
on conflict (email) do nothing;
