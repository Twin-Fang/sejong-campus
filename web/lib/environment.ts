// 오류 제보에 함께 보내는 정보. 화면에 보인 글자를 그대로 보내므로 여기서 화면 글로 만든다
import { currentFeature, FEATURE_GROUPS } from "@/components/features";
import { isPlace } from "@/components/Nav";
import type { InquiryEnvironment } from "./api";

const KEY = "last-screen";
/** 전체 메뉴에 없는 화면의 이름 */
const OTHERS: [string, string][] = [
  ["/study", "수업"], ["/community", "커뮤니티"], ["/chat", "채팅"], ["/notices", "공지"], ["/interests", "관심 분야"], ["/members", "프로필"], ["/charge", "크레딧 충전"], ["/takedown", "게시 중단 요청"],
];
// 브라우저마다 앞의 이름을 함께 적어서 순서대로 본다
const BROWSERS: [string, RegExp][] = [
  ["카카오톡", /KAKAOTALK[/ ](\d+)/], ["Edge", /Edg(?:A|iOS)?\/(\d+)/], ["Whale", /Whale\/(\d+)/], ["삼성 인터넷", /SamsungBrowser\/(\d+)/], ["Opera", /OPR\/(\d+)/],
  ["Firefox", /(?:Firefox|FxiOS)\/(\d+)/], ["Chrome", /(?:Chrome|CriOS)\/(\d+)/], ["Safari", /Version\/(\d+).*Safari/],
];
const DEVICES: [string, RegExp][] = [["iPhone", /iPhone/], ["iPad", /iPad/], ["Android", /Android/], ["Windows 컴퓨터", /Windows/], ["Mac", /Macintosh/], ["Chromebook", /CrOS/], ["Linux 컴퓨터", /Linux/]];

function screenName(path: string): string | null {
  if (path === "/") return "홈";
  const href = currentFeature(path);
  return FEATURE_GROUPS.flatMap((g) => g.items).find((it) => it.href === href)?.label ?? OTHERS.find(([place]) => isPlace(path, place))?.[1] ?? null;
}

/** 보던 화면을 남긴다. 문의하러 오려면 내 정보를 지나므로 내 정보와 그 안의 화면은 뺀다 */
export function rememberScreen(path: string): void {
  const name = isPlace(path, "/me") ? null : screenName(path);
  if (name) sessionStorage.setItem(KEY, name);
}

/** 알 수 없는 것은 null이고 화면에도 보이지 않는다 */
export function readEnvironment(): InquiryEnvironment {
  const agent = navigator.userAgent, browser = BROWSERS.map(([name, pattern]) => ({ name, version: agent.match(pattern)?.[1] })).find((it) => it.version);
  return {
    client: browser ? `${browser.name} ${browser.version}` : null,
    device: DEVICES.find(([, pattern]) => pattern.test(agent))?.[0] ?? null,
    screen: sessionStorage.getItem(KEY),
  };
}
