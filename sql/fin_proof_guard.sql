-- 증빙확인 처리(확인됨·수취완료 ↔ 미확인, 증빙 없음 건 점검됨 ↔ 미점검)는 정채영(cy.j@villagebaby.kr)만
-- 사이트 화면에서 버튼을 숨기는 것과 별개로, 서버에서 막아서 다른 계정(재무·대표·조회 역할 포함)이 우회할 수 없게 함.
-- INSERT(새 신청·수정 재등록): 정채영 외 계정이 '수취완료'로 넣으면 오류 대신 '받을예정'으로 낮춰서 저장 (신청은 막지 않음)
-- UPDATE: 정채영 외 계정이 수취완료 여부·수취일을 바꾸면 오류
-- 사용법: Supabase 대시보드 → SQL Editor → 붙여넣기 → Run
create or replace function public.fin_proof_guard()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_email text := lower(coalesce(auth.jwt()->>'email',''));
begin
  -- SQL Editor·서비스 키 등 로그인 사용자가 아닌 경로는 통과
  if auth.uid() is null then
    return new;
  end if;
  if v_email = 'cy.j@villagebaby.kr' then
    return new;
  end if;
  if tg_op = 'INSERT' then
    if coalesce(new.proof_status,'') = '수취완료' then
      new.proof_status := '받을예정';
      new.proof_received_at := null;
    end if;
    return new;
  end if;
  if (coalesce(old.proof_status,'') = '수취완료') is distinct from (coalesce(new.proof_status,'') = '수취완료')
     or old.proof_received_at is distinct from new.proof_received_at then
    raise exception '증빙확인 처리는 정채영님만 할 수 있어요.';
  end if;
  return new;
end $$;

drop trigger if exists trg_fin_proof_guard on public.fin_payouts;
create trigger trg_fin_proof_guard
  before insert or update on public.fin_payouts
  for each row execute function public.fin_proof_guard();
