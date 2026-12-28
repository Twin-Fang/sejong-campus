import { profilePhotoSrc, type AvatarCode, type StickerType, type StorySticker } from "./api";

// 눌러서 답하는 스티커의 모양과 자리. 앱도 같은 값을 쓴다. 단위는 너비가 393인 화면의 px이다
export const PT = 1080 / 393;
/** 카드의 너비. 없는 것(언급, 링크)은 높이가 PILL인 알약이고 너비가 글에 따라 다르다 */
export const CARD_WIDTH: Partial<Record<StickerType, number>> = { POLL: 240, QUESTION: 280, SLIDER: 238, REACTION: 112 };
export const PILL = 36, PILL_MAX = 300;
/** 사진에 얹을 수 있는 수. 나머지는 하나씩이다 */
export const STICKER_LIMIT: Record<StickerType, number> = { MENTION: 10, LINK: 3, POLL: 1, QUESTION: 1, REACTION: 1, SLIDER: 1 };
export const STICKER_NAME: Record<StickerType, string> = { MENTION: "언급", LINK: "링크", POLL: "설문", QUESTION: "질문", REACTION: "공감", SLIDER: "이모지 막대" };
export const ASK_ANYTHING = "무엇이든 물어보세요!";

/** 물음의 글자 크기와 줄 높이 */
export const TITLE = { POLL: { size: 18, line: 22 }, SLIDER: { size: 18, line: 22 }, QUESTION: { size: 20, line: 24 } };
/** 설문: 가장자리와 보기 사이 8, 보기의 높이 48. 물음은 그 위의 띠에 있다 */
export const OPTION = { gap: 8, height: 48, step: 56 };
export const optionsHeight = (count: number) => count * OPTION.step + OPTION.gap;
/** 이모지 막대: 아래 78 안에 막대가 있다. 이모지(글자 크기 emoji)의 가운데가 from에서 to까지 간다 */
export const TRACK = { below: 78, middle: 38, from: 33.5, to: 204, emoji: 52 };
/** 평균이 보일 때는 카드의 크기를 그대로 두고 막대를 올리고 이모지를 줄여, 그 아래에 평균(가운데가 아래에서 label)을 적는다 */
export const RESULT_TRACK = { middle: 46, emoji: 38, label: 16 };
/** 질문: 얼굴이 카드 위로 22 나오고, 아래 79에 답 칸(높이 49)이 있다 */
export const QUESTION = { face: 22, title: 40, below: 79, field: 49, edge: 16, bottom: 15 };

type Card = { head: string; headText: string; body: string; text: string; field: string; fill: string; hint: string };
/** 카드의 색. 차례가 서버에 두는 style 번호다 */
export const CARDS: Card[] = [
  { head: "#0c1014", headText: "#ffffff", body: "#ffffff", text: "#0c1014", field: "#f0f2f6", fill: "#c9d4ff", hint: "#737373" },
  { head: "#000000", headText: "#ffffff", body: "#262626", text: "#ffffff", field: "#3d3d3f", fill: "#6b6b70", hint: "#c7c7c7" },
  { head: "#8f0022", headText: "#ffffff", body: "#c3002f", text: "#ffffff", field: "#a30027", fill: "#6e001a", hint: "#ffd2d3" },
  { head: "#2437c4", headText: "#ffffff", body: "#465dff", text: "#ffffff", field: "#3349e0", fill: "#1f2fa8", hint: "#dfe4ff" },
  { head: "#0c1014", headText: "#ffffff", body: "#ffc840", text: "#0c1014", field: "#ffe08f", fill: "#ff9f1a", hint: "#5c4300" },
];
/** 알약의 색. mark는 @와 링크 그림이다. 첫 모양의 링크 그림만 파란색(#029af7)이다 */
export const PILLS: { body: string; text: string; mark: string }[] = [
  { body: "#ffffff", text: "#0c1014", mark: "#e40068" },
  { body: "#262626", text: "#ffffff", mark: "#ffffff" },
  { body: "#c3002f", text: "#ffffff", mark: "#ffffff" },
  { body: "#465dff", text: "#ffffff", mark: "#ffffff" },
  { body: "#ffc840", text: "#0c1014", mark: "#0c1014" },
];
/** 공감의 바탕. 셋째는 바탕 없이 이모지가 커진다 */
export const DISCS = ["#ffffff", "#262626", null];
export const stylesOf = (type: StickerType) => (type === "REACTION" ? DISCS.length : CARDS.length);
/** 모르는 번호는 첫 모양으로 그린다 */
export const pickStyle = <T>(list: T[], style: number): T => (style in list ? list[style] : list[0]);

/** 질문 위의 얼굴. 단체는 이름의 첫 글자다 */
type FaceImage = { image: HTMLImageElement; /** 캐릭터가 아니라 사진이면 원을 꽉 채운다 */ photo: boolean };
export type StickerFace = FaceImage | { letter: string } | null;
/** 그리는 데 쓰는 것. 답과 결과는 볼 때만 있다 */
export type StickerLook = {
  type: StickerType; style: number; text: string; options: string[]; emoji: string; url: string; name: string; memberId: string | null; face: StickerFace;
  answered?: boolean; myValue?: number | null; result?: StorySticker["result"]; /** 막대의 지금 자리(0~100) */ value?: number; /** 결과가 차오른 만큼(0~1) */ filled?: number;
};

const faces = new Map<string, Promise<FaceImage>>();
async function openFace(src: string): Promise<HTMLImageElement> {
  const image = new Image();
  image.src = src;
  await image.decode();
  return image;
}
// 다른 주소의 사진을 바로 그리면 캔버스를 파일로 만들 수 없어 내용을 받아서 그린다. 화면에 보이려고 받아 둔 것은 다시 쓸 수 없다
async function openPhoto(photo: string): Promise<FaceImage> {
  const res = await fetch(profilePhotoSrc(photo), { credentials: "include", cache: "reload" });
  if (!res.ok) throw new Error("사진을 받지 못했어요");
  const url = URL.createObjectURL(await res.blob());
  try { return { image: await openFace(url), photo: true }; } finally { URL.revokeObjectURL(url); }
}
/** 스티커에 그릴 얼굴. 사진을 받지 못하면 캐릭터다 */
export function loadFace(code: AvatarCode, photo: string | null): Promise<FaceImage> {
  const key = photo ?? code, found = faces.get(key);
  if (found) return found;
  const character = async () => ({ image: await openFace(`/avatars/${code}.webp`), photo: false }), loading = photo ? openPhoto(photo).catch(character) : character();
  loading.catch(() => faces.delete(key));
  faces.set(key, loading);
  return loading;
}

/** 서버의 값에서 그릴 것을 만든다 */
export const lookOf = (it: StorySticker, face: StickerFace): StickerLook => ({ ...it, emoji: it.emoji ?? "", url: it.url ?? "", text: it.text ?? "", name: it.mention?.name ?? "", memberId: it.mention?.memberId ?? null, face });
/** 사진에 대한 너비와 높이(비율)에서 그릴 칸을 구한다. 카드는 너비로, 알약은 높이로 크기를 정한다 */
export function boxOf({ type, width, height }: Pick<StorySticker, "type" | "width" | "height">): [number, number] {
  const card = CARD_WIDTH[type], w = width * 393, h = (height * 1920) / PT;
  return card ? [card, (h * card) / w] : [(w * PILL) / h, PILL];
}
/** 몇 %인지. 답이 없으면 0이다 */
export const share = (count: number, total: number) => (total ? Math.round((count / total) * 100) : 0);

// 서버의 WebLink와 같다. @가 든 주소는 다른 사이트처럼 보일 수 있어 받지 않는다
const LINK = /^https:\/\/[A-Za-z0-9.-]+\.[A-Za-z]{2,}(:[0-9]+)?([/?#]\S*)?$/;
/** 적은 주소에 https를 붙인다. 열 수 없는 주소면 null이다 */
export function toLink(value: string): string | null {
  const text = value.trim(), url = URL.parse(text.includes("://") ? text : `https://${text}`)?.href;
  return url && url.length <= 500 && LINK.test(url) ? url : null;
}
export const hostOf = (url: string) => URL.parse(url)?.host ?? url;
