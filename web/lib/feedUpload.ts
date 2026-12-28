import { useSyncExternalStore } from "react";
import { ApiError, createFeedPost, createStory, uploadAttachment, type FeedAudience, type FeedRatio, type MyOfficial, type StickerBody } from "./api";
import { reloadFeeds } from "./feed";
import { toast, toastError } from "./toast";

/** 올릴 사진과 글. ids는 이미 올린 사진이라 다시 시도할 때 건너뛴다. failed가 있으면 멈춘 것이고, 그사이 단체 이름으로 올릴 수 없게 됐으면 lost다 */
export type Upload = { to: "feed" | "story"; blobs: Blob[]; preview: string; content: string; ratio: FeedRatio; audience: FeedAudience; account: MyOfficial | null; stickers: StickerBody[]; ids: string[]; failed: string | null; lost?: boolean };

/** 단체 이름으로 올릴 수 없다는 서버의 까닭. 운영자에서 빠졌거나 계정이 멈췄다 */
const LOST = ["OFFICIAL_OPERATOR_ONLY", "OFFICIAL_ACCOUNT_CLOSED"];

// 올리는 동안 다른 화면을 볼 수 있게 화면 밖에 둔다
let current: Upload | null = null;
const listeners = new Set<() => void>();
const subscribe = (listener: () => void) => { listeners.add(listener); return () => { listeners.delete(listener); }; };
export const useUpload = () => useSyncExternalStore(subscribe, () => current, () => null);
const warn = (e: BeforeUnloadEvent) => e.preventDefault();

function set(next: Upload | null): void {
  if (current && !next) URL.revokeObjectURL(current.preview);
  current = next;
  if (next && !next.failed) addEventListener("beforeunload", warn);
  else removeEventListener("beforeunload", warn);
  listeners.forEach((listener) => listener());
}

async function run(upload: Upload): Promise<void> {
  let now: Upload = { ...upload, failed: null, lost: false };
  set(now);
  const story = now.to === "story", { content, ratio, audience, account } = now, accountId = account?.id ?? null;
  try {
    for (const blob of now.blobs.slice(now.ids.length)) {
      const { id } = await uploadAttachment(new File([blob], "photo.jpg", { type: blob.type }), story ? "STORY_IMAGE" : "FEED_IMAGE");
      now = { ...now, ids: [...now.ids, id] };
      set(now);
    }
    if (story) await createStory({ photoId: now.ids[0], content, audience, accountId, stickers: account ? now.stickers.filter((it) => it.type !== "MENTION") : now.stickers });
    else await createFeedPost({ photoIds: now.ids, content, ratio, audience, accountId });
  } catch (err) {
    const known = err instanceof ApiError && err.reason !== "NO_SERVER";
    set({ ...now, failed: known ? err.message : "인터넷 연결을 확인하고 다시 올려 주세요.", lost: known && LOST.includes(err.reason) });
    toastError("사진을 올리지 못했어요. 피드에서 다시 올릴 수 있어요.");
    return;
  }
  set(null);
  reloadFeeds();
  toast(account ? `${account.name} 이름으로 올렸어요` : story ? "스토리를 올렸어요" : "사진을 올렸어요");
}

/** 올리기 시작한다. 앞의 것이 남아 있으면 false다 */
export function startUpload(upload: Omit<Upload, "ids" | "failed" | "preview">): boolean {
  if (current) return false;
  void run({ ...upload, ids: [], failed: null, preview: URL.createObjectURL(upload.blobs[0]) });
  return true;
}
export const retryUpload = () => { if (current?.failed) void run(current); };
/** 적은 글과 사진을 그대로 두고 내 이름으로 올린다 */
export const uploadAsMe = () => { if (current?.failed) void run({ ...current, account: null }); };
export const stopUpload = () => { if (current?.failed) set(null); };
