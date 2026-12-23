// 의심 공지 API의 고정 응답. 새로 고치면 처음으로 돌아간다. 저장값·다시 읽은 값·근거 문장은 지어낸 예시다.
import type { NoticeCorrection, NoticeReview, NoticeReviewPage, ReviewNotice, ReviewStatus } from "./api";
import { INTERESTS } from "./interests";
import { fail, getAdminMe, wait } from "./mock-admin";

const Q = "https://www.sejong.ac.kr/kor/intro/";
const n = (id: string, source: string, title: string, category: string, publishedAt: string, applyStart: string | null, applyEnd: string | null, url: string): ReviewNotice =>
  ({ id, source, title, category, publishedAt, applyStart, applyEnd, url });

let notices: ReviewNotice[] = [
  n("n1", "국제교류", "2027 가을학기 아웃바운드 교환학생 모집 공고 (2차)", "EXCHANGE", "2026-12-14", "2026-12-14", "2026-12-24", `${Q}notice4.do?mode=view&articleNo=898059`),
  n("n2", "장학", "2027-1학기 국가근로 장학생 신청 안내", "GENERAL", "2026-11-24", "2026-11-24", "2027-01-07", `${Q}notice7.do?mode=view&articleNo=896882`),
  n("n3", "국제교류", "2027-2028 중국 정부초청 장학생 선발 안내", "SCHOLARSHIP", "2026-12-03", null, "2027-02-05", `${Q}notice4.do?mode=view&articleNo=897072`),
  n("n4", "경영전문대학원", "2027학년도 1학기 재학생 등록 안내", "ACADEMIC", "2026-12-11", "2027-02-16", "2027-02-19", "https://www.sejong.ac.kr"),
  n("n5", "산업대학원", "2027학년도 1학기 재학생 등록 안내", "ACADEMIC", "2026-12-12", "2027-02-22", "2027-02-25", "https://www.sejong.ac.kr"),
  n("n6", "공공정책대학원", "2027학년도 1학기 재학생 등록 안내", "ACADEMIC", "2026-12-15", "2027-02-22", "2027-02-26", "https://www.sejong.ac.kr"),
];

type Row = Omit<NoticeReview, "notices"> & { noticeIds: string[] };
const row = (id: string, type: Row["type"], noticeIds: string[], suggestion: NoticeCorrection | null, evidence: string | null): Row =>
  ({ id, type, noticeIds, suggestion, evidence, status: "OPEN", createdAt: "2026-12-23T09:00:00+09:00", handledAt: null, handledBy: null });
const suggest = (category: string, applyStart: string | null, applyEnd: string | null) => ({ category, applyStart, applyEnd });

let reviews: Row[] = [
  row("r1", "DATE", ["n1"], suggest("EXCHANGE", "2026-12-14", "2026-12-31"), "접수 기간: 2026. 12. 14.(월) ~ 12. 31.(목) 17:00 (연장)"),
  row("r2", "SCHEDULE_CONFLICT", ["n4", "n5", "n6"], null, null),
  row("r3", "CATEGORY", ["n2"], suggest("SCHOLARSHIP", "2026-11-24", "2027-01-07"), "2027-1학기 국가근로 장학생으로 선발되기를 희망하는 학생은 기간 안에 신청해 주세요."),
  row("r4", "DATE", ["n3"], suggest("SCHOLARSHIP", "2026-12-07", "2027-01-15"), "온라인 접수는 2026. 12. 7.부터 2027. 1. 15.까지이며 이후 서류를 냅니다."),
];

const view = ({ noticeIds, ...r }: Row): NoticeReview => ({ ...r, notices: noticeIds.map((id) => notices.find((x) => x.id === id)!) });

export async function getNoticeReviews(status: ReviewStatus, size: number): Promise<NoticeReviewPage> {
  await getAdminMe();
  const all = reviews.filter((r) => r.status === status);
  return { content: all.slice(0, size).map(view), page: { size, number: 0, totalElements: all.length, totalPages: Math.ceil(all.length / size) } };
}

export async function putNoticeCorrection(noticeId: string, body: NoticeCorrection): Promise<void> {
  await getAdminMe();
  if (!notices.some((x) => x.id === noticeId)) return fail(404, "NOT_FOUND", "공지를 찾지 못했어요.");
  if (!INTERESTS.some((i) => i.code === body.category)) return fail(400, "INVALID_VALUE", "분야를 골라 주세요.");
  if (body.applyStart && body.applyEnd && body.applyStart > body.applyEnd) return fail(400, "INVALID_VALUE", "마감일을 시작일 뒤로 골라 주세요.");
  notices = notices.map((x) => (x.id === noticeId ? { ...x, ...body } : x));
}

export async function putNoticeReviewStatus(id: string, status: Exclude<ReviewStatus, "OPEN">): Promise<NoticeReview> {
  const { username } = await getAdminMe();
  const old = reviews.find((r) => r.id === id);
  if (!old) return fail(404, "NOT_FOUND", "이미 없어진 항목이에요.");
  const next: Row = { ...old, status, handledBy: username, handledAt: new Date().toISOString() };
  reviews = reviews.map((r) => (r.id === id ? next : r));
  return wait(view(next));
}
