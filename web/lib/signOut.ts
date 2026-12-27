import { clearPlaces } from "./kakao";

const KEY = "cg-signed-out-at";
/** 로그아웃하거나 탈퇴한 때를 적어 둔다. 카카오맵에서 불러온 것도 지운다 */
export function markSignedOut(): void {
  localStorage.setItem(KEY, new Date().toISOString());
  clearPlaces();
}
/** 뒤로 가기는 브라우저가 이전 화면을 통째로 되살려 로그인을 다시 확인하지 않는다. 그 화면을 연 뒤에 로그아웃했으면 가리고 새로 연다. */
export function reloadAfterSignOut() {
  const opened = localStorage.getItem(KEY);
  const check = (e: PageTransitionEvent) => {
    if (!e.persisted || localStorage.getItem(KEY) === opened) return;
    document.documentElement.style.display = "none";
    location.reload();
  };
  window.addEventListener("pageshow", check);
  return () => window.removeEventListener("pageshow", check);
}
