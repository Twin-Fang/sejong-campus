// 학생 서비스 API의 고정 응답. 새로 고치면 처음으로 돌아간다. 올클 말고는 지어낸 예시다.
import type { AdminShowcase, AdPeriod, MyShowcase, Paged, Showcase, ShowcaseAd, ShowcaseInput, ShowcaseList, ShowcaseStatus, UploadedImage } from "./api";
import { getMe } from "./mock";
import { fail, getAdminMe, wait } from "./mock-admin";

type Row = AdminShowcase & { mine: boolean };
const item = (id: string, name: string, summary: string, category: Showcase["category"], maker: string, color: string): Showcase =>
  ({ id, name, summary, description: `${summary}\n\n개발용 예시 소개예요.`, category, maker, webUrl: "https://example.com", appUrl: null, color, image: null });
const row = (showcase: Showcase, status: ShowcaseStatus, mine = false, ads: ShowcaseAd[] = [], rejectReason: string | null = null): Row =>
  ({ showcase, status, rejectReason, createdAt: "2026-12-22T10:00:00+09:00", version: 0, handledAt: null, handledBy: null, ads, mine });
const today = () => new Intl.DateTimeFormat("sv-SE", { timeZone: "Asia/Seoul" }).format(new Date());

let next = 10;
const images = new Map<string, UploadedImage>();
let rows: Row[] = [
  row(item("s1", "올클", "수강신청 연습과 시간표를 한곳에서 해요", "COURSE", "올클 팀", "#0f6b4f"), "APPROVED", false,
    [{ id: "a1", startsOn: "2026-12-01", endsOn: "2027-03-01", impressionCount: 128, clickCount: 9, createdBy: "tester1" }]),
  row(item("s2", "졸업 계산기", "남은 학점을 한눈에 보여 줘요", "GRADUATION", "예시 팀", "#f2d16b"), "APPROVED"),
  row(item("s3", "빈자리 알림", "학생식당이 붐비는지 알려 줘요", "LIFE", "테스트학생2", "#2b3a67"), "REJECTED", true, [], "서비스 주소가 열리지 않아요. 주소를 확인해 주세요."),
  row(item("s4", "강의실 지도", "강의실까지 가는 길을 알려 줘요", "FACILITY", "테스트학생2", "#a51c30"), "PENDING", true),
];

const open = () => rows.filter((r) => r.status === "APPROVED");
const find = (id: string) => rows.find((r) => r.showcase.id === id);
const notFound = () => fail(404, "RESOURCE_NOT_FOUND", "요청한 내용을 찾지 못했어요.");
const needLogin = async () => { if (!(await getMe())) await fail(401, "LOGIN_REQUIRED", "로그인한 뒤에 다시 시도해 주세요."); };
const toMine = ({ showcase, status, rejectReason, createdAt }: Row): MyShowcase => ({ showcase, status, rejectReason, createdAt });
const admin = ({ mine: _mine, ...r }: Row): AdminShowcase => r;
const replace = (r: Row) => { rows = rows.map((old) => (old.showcase.id === r.showcase.id ? r : old)); return r; };
const countAd = (adId: string, key: "impressionCount" | "clickCount") => {
  rows = rows.map((r) => ({ ...r, ads: r.ads.map((ad) => (ad.id === adId ? { ...ad, [key]: ad[key] + 1 } : ad)) }));
  return wait(undefined);
};

export function getShowcases(): Promise<ShowcaseList> {
  const now = today();
  const running = open().flatMap((r) => r.ads.filter((ad) => ad.startsOn <= now && now <= ad.endsOn).map((ad) => ({ id: ad.id, showcase: r.showcase })));
  return wait({ ad: running[0] ?? null, showcases: open().map((r) => r.showcase) });
}
export function getShowcase(id: string): Promise<Showcase> {
  const found = open().find((r) => r.showcase.id === id);
  return found ? wait(found.showcase) : notFound();
}
export const addAdImpression = (adId: string) => countAd(adId, "impressionCount");
export const addAdClick = (adId: string) => countAd(adId, "clickCount");

export async function getMyShowcases(): Promise<MyShowcase[]> {
  await needLogin();
  return wait(rows.filter((r) => r.mine).map(toMine));
}
const fromInput = (id: string, { imageFileId, ...body }: ShowcaseInput): Showcase =>
  ({ id, ...body, image: (imageFileId ? images.get(imageFileId) : null) ?? null });
export async function createShowcase(body: ShowcaseInput): Promise<MyShowcase> {
  await needLogin();
  if (rows.filter((r) => r.mine).length >= 10) return fail(400, "TOO_MANY_SHOWCASES", "서비스는 10개까지 알릴 수 있어요. 쓰지 않는 서비스를 지운 뒤 다시 시도해 주세요.");
  const created = row(fromInput(`s${next++}`, body), "PENDING", true);
  rows = [created, ...rows];
  return wait(toMine(created));
}
export async function putShowcase(id: string, body: ShowcaseInput): Promise<MyShowcase> {
  await needLogin();
  const old = find(id);
  if (!old?.mine) return notFound();
  return wait(toMine(replace({ ...old, showcase: fromInput(id, body), status: "PENDING", rejectReason: null, version: old.version + 1 })));
}
export async function deleteShowcase(id: string): Promise<void> {
  await needLogin();
  if (!find(id)?.mine) return notFound();
  rows = rows.filter((r) => r.showcase.id !== id);
}
export function uploadShowcaseImage(file: File): Promise<UploadedImage> {
  const image = { id: `f${next++}`, originalName: file.name, url: URL.createObjectURL(file) };
  images.set(image.id, image);
  return wait(image);
}

export async function getAdminShowcases(status: ShowcaseStatus, page: number): Promise<Paged<AdminShowcase>> {
  await getAdminMe();
  const all = rows.filter((r) => r.status === status);
  return wait({ content: all.slice(page * 20, (page + 1) * 20).map(admin), page: { size: 20, number: page, totalElements: all.length, totalPages: Math.ceil(all.length / 20) } });
}
export async function putShowcaseStatus(id: string, body: { status: ShowcaseStatus; rejectReason: string | null; version: number }): Promise<AdminShowcase> {
  const { username } = await getAdminMe();
  const old = find(id);
  if (!old) return notFound();
  if (old.version !== body.version) return fail(409, "SHOWCASE_CHANGED", "그사이 내용이 바뀌었어요. 화면을 새로 고친 뒤 다시 확인해 주세요.");
  return wait(admin(replace({ ...old, status: body.status, rejectReason: body.status === "REJECTED" ? body.rejectReason : null, version: old.version + 1, handledBy: username, handledAt: new Date().toISOString() })));
}
export async function createShowcaseAd(id: string, period: AdPeriod): Promise<ShowcaseAd> {
  const { username } = await getAdminMe();
  const old = find(id);
  if (!old) return notFound();
  const ad = { id: `a${next++}`, ...period, impressionCount: 0, clickCount: 0, createdBy: username };
  replace({ ...old, ads: [ad, ...old.ads] });
  return wait(ad);
}
export async function putShowcaseAd(adId: string, period: AdPeriod): Promise<ShowcaseAd> {
  await getAdminMe();
  const old = rows.find((r) => r.ads.some((ad) => ad.id === adId));
  if (!old) return notFound();
  const updated = replace({ ...old, ads: old.ads.map((ad) => (ad.id === adId ? { ...ad, ...period } : ad)) });
  return wait(updated.ads.find((ad) => ad.id === adId)!);
}
export async function deleteShowcaseAd(adId: string): Promise<void> {
  await getAdminMe();
  rows = rows.map((r) => ({ ...r, ads: r.ads.filter((ad) => ad.id !== adId) }));
}
