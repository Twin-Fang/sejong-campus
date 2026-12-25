// 화면별 이용 통계(GA4). 번호가 든 주소는 /clubs/:id처럼 바꾸고, 검색어와 화면 제목은 보내지 않는다.
// 스트림의 "향상된 측정"은 꺼 둔다. 켜면 주소가 바뀔 때마다 원래 주소가 한 번 더 간다
const GA_ID = "G-5STNB1N2YP";
const HOST = "www.sejong-campus.chuseok22.com";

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

function toRoute(path: string, params: Params): string {
  const names = new Map(Object.entries(params).flatMap(([name, value]) => (typeof value === "string" ? [[decodeURIComponent(value), name]] : [])));
  return path.split("/").map((part) => { const name = names.get(decodeURIComponent(part)); return name ? `:${name}` : part; }).join("/");
}

/** 본 화면을 남기고, 화면을 떠날 때 부를 함수를 돌려준다. 운영 주소의 학생 화면에서만 남긴다 */
export function recordScreen(path: string, params: Params): (() => void) | undefined {
  if (location.hostname !== HOST || path.startsWith("/admin")) return;
  const route = toRoute(path, params);
  // 우리 화면에서 온 것이면 그 화면의 틀을, 밖에서 왔으면 어느 사이트인지만 남긴다
  const outside = document.referrer && new URL(document.referrer).origin !== location.origin ? new URL(document.referrer).origin : "";
  const page = { page_location: location.origin + route, page_title: route, page_referrer: lastLocation || outside };
  lastLocation = page.page_location;
  setOff(false);
  // 머문 시간처럼 gtag.js가 스스로 보내는 기록에도 바꾼 주소를 쓴다
  gtag("set", page);
  if (!isStarted) start();
  gtag("event", "page_view", page);
  return () => setOff(true);
}

function start(): void {
  isStarted = true;
  gtag("js", new Date());
  gtag("config", GA_ID, { send_page_view: false, allow_google_signals: false, allow_ad_personalization_signals: false });
  const script = document.createElement("script");
  script.async = true;
  script.src = `https://www.googletagmanager.com/gtag/js?id=${GA_ID}`;
  document.head.append(script);
}
