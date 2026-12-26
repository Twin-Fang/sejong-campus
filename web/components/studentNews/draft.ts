import { studentNewsPosterUrl, uploadAttachment, uploadedUrl, type ClubEvent, type MyStudentNews, type StudentNewsContent, type StudentNewsHost, type StudentNewsInput, type StudentNewsKind } from "@/lib/api";
import { seoulTime } from "@/lib/when";
import type { PickedPoster } from "./PosterPicker";

/** 적고 있는 소식. 때는 입력칸의 값이라 한국 시각의 글자다 */
export type Draft = { clubId: string | null; groupId: string | null; kind: StudentNewsKind | null; title: string; posters: PickedPoster[]; startsAt: string; endsAt: string; place: string; description: string; linkUrl: string };
export const EMPTY: Draft = { clubId: null, groupId: null, kind: null, title: "", posters: [], startsAt: "", endsAt: "", place: "", description: "", linkUrl: "" };

export const toDraft = (it: StudentNewsContent, { club, group }: StudentNewsHost, posters: PickedPoster[]): Draft => ({
  clubId: club?.id ?? null, groupId: group?.id ?? null, kind: it.kind, title: it.title, posters, startsAt: seoulTime(it.startsAt), endsAt: seoulTime(it.endsAt), place: it.place ?? "", description: it.description, linkUrl: it.linkUrl ?? "",
});
/** 부원에게 쓴 설명, 참가비, 신청서는 옮기지 않는다 */
export const fromEvent = (clubId: string, { name, startsAt, endsAt, place }: ClubEvent): Draft => ({ ...EMPTY, clubId, kind: "GATHERING", title: name, startsAt: seoulTime(startsAt), endsAt: endsAt ? seoulTime(endsAt) : "", place: place ?? "" });
/** 올린 소식을 고칠 때. 고친 내용이 있으면 그것을 이어서 고친다 */
export function editDraft({ news, status, edit }: MyStudentNews): Draft {
  const content = status === "APPROVED" && edit ? edit.content : news;
  return toDraft(content, news.host, content.posterIds.map((id) => ({ id, url: studentNewsPosterUrl(news.id, id) })));
}
export async function uploadPoster(file: File): Promise<PickedPoster> {
  const { id } = await uploadAttachment(file, "STUDENT_NEWS_POSTER");
  return { id, url: uploadedUrl(id) };
}
/** 끝난 소식을 새로 올릴 때. 포스터는 그 소식에 붙어 있어 새로 올리고, 때는 다시 고르게 비운다 */
export async function copyDraft({ news }: MyStudentNews): Promise<Draft> {
  const posters: PickedPoster[] = [];
  for (const id of news.posterIds) {
    const file = await fetch(studentNewsPosterUrl(news.id, id), { credentials: "include" }).then((it) => (it.ok ? it.blob() : null), () => null);
    if (file) posters.push(await uploadPoster(new File([file], `poster.${file.type.split("/")[1]}`, { type: file.type })));
  }
  return { ...toDraft(news, news.host, posters), startsAt: "", endsAt: "" };
}

const toIso = (value: string) => new Date(`${value}:00+09:00`).toISOString();
export const toInput = (it: Draft): StudentNewsInput => ({
  clubId: it.clubId, groupId: it.groupId, kind: it.kind!, title: it.title.trim(), startsAt: toIso(it.startsAt), endsAt: toIso(it.endsAt), place: it.place.trim() || null, description: it.description.trim(), linkUrl: it.linkUrl.trim() || null, posterIds: it.posters.map(({ id }) => id),
});
/** 때를 잘못 골랐을 때의 말. 괜찮으면 빈 글이다 */
export function periodError({ startsAt, endsAt }: Draft, now = Date.now()): string {
  if (!startsAt || !endsAt) return "";
  if (endsAt <= startsAt) return "끝나는 때를 시작하는 때보다 뒤로 골라 주세요.";
  return Date.parse(toIso(endsAt)) <= now ? "끝나는 때를 지금보다 뒤로 골라 주세요." : "";
}
export const linkError = ({ linkUrl }: Draft) => (linkUrl.trim() && !/^https?:\/\/[a-z0-9.-]+\.[a-z]{2,}(:\d+)?([/?#]\S*)?$/i.test(linkUrl.trim()) ? "http://나 https://로 시작하는 주소를 적어 주세요." : "");
