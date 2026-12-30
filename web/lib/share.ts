import { toast } from "@/lib/toast";

// 링크로 주고받는 화면. 앱의 open_link.dart, apple-app-site-association, AndroidManifest.xml과 같이 고친다
const ID = "[0-9a-f-]{36}";
const SHARED = new RegExp(
  `^(?:/(?:notices|events|market|clubs|services|promotions|student-news|nearby|exams)/${ID}`
  + `|/community/(?:(?:feed|gather|accounts)/)?${ID}`
  + `|/graduate/(?:recruits/${ID}|labs/[^/]+)`
  + "|/reviews/[^/]+/[^/]+"
  + "|/(?:cafeteria|classrooms(?:/(?:study|lounge|reading))?|map|freshman|games(?:/(?:lunch|ladder|wheel))?))$",
);
const PACKAGE = "com.twinfang.sejongcampus";

/** 공유할 화면이면 보낼 주소(건물을 고른 지도와 빈 강의실만 ? 뒤를 남긴다), 본인만 보는 화면처럼 아니면 null. */
export function sharedPath(url: string): string | null {
  const { pathname, searchParams } = new URL(url, "https://any");
  if (!SHARED.test(pathname)) return null;
  const building = searchParams.get("building");
  return building ? `${pathname}?building=${encodeURIComponent(building)}` : pathname;
}

/** 초대 링크의 화면(약속, 채팅방, 친구, 동아리, 가입, 미니게임 방)이면 앱에서 열 주소, 아니면 null. 초대 화면에는 공유 버튼을 붙이지 않는다. */
export function invitePath(url: string): string | null {
  const { pathname, searchParams } = new URL(url, "https://any");
  if (new RegExp(`^/games/rooms/${ID}$`).test(pathname)) return pathname;
  if (!/^\/(meets\/join|chat\/join|friends\/add|clubs\/join|invite)$/.test(pathname)) return null;
  const key = searchParams.get("code") ? "code" : pathname === "/clubs/join" && searchParams.get("club") ? "club" : null;
  return key && `${pathname}?${key}=${encodeURIComponent(searchParams.get(key)!)}`;
}

/**
 * 앱의 같은 화면을 연다. 앱 안에서 뜨는 브라우저는 https 링크를 앱에 넘기지 않아 앱 전용 주소를 부른다.
 * 앱 전용 주소도 막는 곳이면 false다. 카카오톡과 라인은 바깥 브라우저로 넘기고, 거기서 한 번 더 누른다.
 */
export function openInApp(path: string): boolean {
  const agent = navigator.userAgent, web = location.origin + path;
  if (/kakaotalk/i.test(agent)) location.href = `kakaotalk://web/openExternal?url=${encodeURIComponent(web)}`;
  else if (/ line\//i.test(agent)) location.href = `${web}${path.includes("?") ? "&" : "?"}openExternalBrowser=1`;
  else if (/instagram|fbav|fb_iab|threads/i.test(agent)) return false;
  // 앱이 없으면 Android는 보던 웹 화면에 남는다
  else if (/android/i.test(agent)) location.href = `intent://open${path}#Intent;scheme=sejongcampus;package=${PACKAGE};S.browser_fallback_url=${encodeURIComponent(web)};end`;
  else location.href = `sejongcampus://open${path}`;
  return true;
}

export async function copyLink(url: string) {
  try {
    await navigator.clipboard.writeText(url);
    toast("링크를 복사했어요");
  } catch {
    toast("링크를 복사하지 못했어요. 다시 시도해 주세요.", "error");
  }
}

/** 휴대폰의 공유 창을 띄우고, 공유 창이 없는 브라우저는 복사한다. */
export async function share(url: string, failed: string, text?: string) {
  try {
    if (navigator.share) await navigator.share({ url, text });
    else {
      await navigator.clipboard.writeText(text ? `${text}\n${url}` : url);
      toast("링크를 복사했어요");
    }
  } catch (err) {
    // 공유 창을 그냥 닫은 것은 알리지 않는다
    if (!(err instanceof DOMException && err.name === "AbortError")) toast(failed, "error");
  }
}
