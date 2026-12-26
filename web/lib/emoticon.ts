import type { EmoticonStatus } from "./api";

export const EMOTICONS = "/emoticons";
export const MIN_EMOTICONS = 8, MAX_EMOTICONS = 24, NAME_LENGTH = 10;
/** 신청한 묶음의 상태. 만든 학생에게 보인다 */
export const STATUS_LABELS: Record<EmoticonStatus, string> = { PENDING: "확인을 기다려요", APPROVED: "공개하고 있어요", REJECTED: "돌려보냈어요", CLOSED: "내렸어요", BLOCKED: "지금은 쓸 수 없어요" };

const IMAGE_LIMIT = 1024 * 1024;
export const IMAGE_TYPES = ["image/png", "image/webp"];
/** 올릴 수 없는 그림이면 까닭을, 올릴 수 있으면 빈 글을 준다. 움직이는 그림은 서버가 거른다 */
export async function problemOf(file: File): Promise<string> {
  if (!IMAGE_TYPES.includes(file.type)) return "PNG나 WEBP 그림을 골라 주세요.";
  if (file.size > IMAGE_LIMIT) return "그림 하나에 1MB까지 올릴 수 있어요.";
  const image = await createImageBitmap(file).catch(() => null);
  if (!image) return "그림을 열지 못했어요. 다른 그림을 골라 주세요.";
  const square = image.width === image.height;
  image.close();
  return square ? "" : "가로와 세로가 같은 그림을 골라 주세요.";
}

const MAX_RECENT = 16, recentKey = (memberId: string) => `recent-emoticons-${memberId}`;
/** 최근에 보낸 이모티콘의 id. 이 기기에만 둔다 */
export function getRecent(memberId: string): string[] {
  return localStorage.getItem(recentKey(memberId))?.split(",").filter(Boolean) ?? [];
}
export const addRecent = (memberId: string, id: string) =>
  localStorage.setItem(recentKey(memberId), [id, ...getRecent(memberId).filter((it) => it !== id)].slice(0, MAX_RECENT).join());
