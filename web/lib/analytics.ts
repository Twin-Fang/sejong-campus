// 화면별 이용 통계(GA4). 번호가 든 주소는 /clubs/:id처럼 바꾸고, 검색어와 화면 제목은 보내지 않는다.
// 스트림의 "향상된 측정"은 꺼 둔다. 켜면 GA가 주소가 바뀌는 것을 따로 세어 두 번 남을 수 있다
const GA_ID = "G-5STNB1N2YP";
const HOST = "www.sejong-campus.chuseok22.com";
const OFF_KEY = "usage-stats-off";
const CHANGED = "usage-stats-changed";

type Params = Record<string, string | string[] | undefined>;

let isStarted = false;
let lastLocation = "";

// gtag.js는 배열이 아니라 arguments를 읽는다
const gtag: (...args: unknown[]) => void = function () {
  // eslint-disable-next-line prefer-rest-params
  layer().push(arguments);
};
const layer = () => ((window as unknown as { dataLayer?: unknown[] }).dataLayer ??= []);

/** 앞으로의 기록을 멈추거나 다시 켠다. 관리자 화면으로 옮긴 뒤에도 머문 시간이 가지 않게 한다 */
function setOff(isOff: boolean): void {
  (window as unknown as Record<string, boolean>)[`ga-disable-${GA_ID}`] = isOff;
}

/** 이 브라우저에서 이용 통계를 보내는지. 끄기 전에는 보낸다 */
export const sendsUsage = (): boolean => localStorage.getItem(OFF_KEY) === null;

export function setSendsUsage(sends: boolean): void {
  if (sends) localStorage.removeItem(OFF_KEY);
  else localStorage.setItem(OFF_KEY, "1");
  setOff(!sends);
  dispatchEvent(new Event(CHANGED));
}

/** 다른 탭에서 바꾼 것도 함께 알린다 */
export function subscribeUsage(onChange: () => void): () => void {
  addEventListener(CHANGED, onChange);
  addEventListener("storage", onChange);
  return () => { removeEventListener(CHANGED, onChange); removeEventListener("storage", onChange); };
}

function toRoute(path: string, params: Params): string {
  const names = new Map(Object.entries(params).flatMap(([name, value]) => (typeof value === "string" ? [[decodeURIComponent(value), name]] : [])));
  return path.split("/").map((part) => { const name = names.get(decodeURIComponent(part)); return name ? `:${name}` : part; }).join("/");
}

/** 본 화면을 남기고, 화면을 떠날 때 부를 함수를 돌려준다. 운영 주소의 학생 화면에서만 남긴다 */
export function recordScreen(path: string, params: Params): (() => void) | void {
  if (location.hostname !== HOST || path.startsWith("/admin")) return;
  if (!sendsUsage()) return setOff(true);
  const route = toRoute(path, params);
  // 우리 화면에서 온 것이면 그 화면의 틀을, 밖에서 왔으면 어느 사이트인지만 남긴다
  const outside = document.referrer && new URL(document.referrer).origin !== location.origin ? new URL(document.referrer).origin : "";
  const page = { page_location: location.origin + route, page_title: route, page_referrer: lastLocation || outside };
  lastLocation = page.page_location;
  setOff(false);
  // gtag.js가 스스로 보내는 첫 화면과 머문 시간에도 바꾼 주소를 쓴다. start보다 먼저 불러야 첫 화면에 원래 주소가 가지 않는다
  gtag("set", page);
  // 첫 화면은 config가 남긴다. send_page_view를 꺼도 가므로 여기서 또 보내면 두 번 남는다
  if (isStarted) gtag("event", "page_view", page);
  else start();
  return () => setOff(true);
}

function start(): void {
  isStarted = true;
  gtag("js", new Date());
  gtag("config", GA_ID, { allow_google_signals: false, allow_ad_personalization_signals: false });
  const script = document.createElement("script");
  script.async = true;
  script.src = `https://www.googletagmanager.com/gtag/js?id=${GA_ID}`;
  document.head.append(script);
}
