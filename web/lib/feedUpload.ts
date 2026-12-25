import { useSyncExternalStore } from "react";
import { ApiError, createFeedPost, createStory, uploadAttachment, type FeedAudience, type FeedRatio } from "./api";
import { reloadFeeds } from "./feed";
import { toast, toastError } from "./toast";

/** 올릴 사진과 글. ids는 이미 올린 사진이라 다시 시도할 때 건너뛴다. failed가 있으면 멈춘 것이다 */
export type Upload = { to: "feed" | "story"; blobs: Blob[]; preview: string; content: string; ratio: FeedRatio; audience: FeedAudience; ids: string[]; failed: string | null };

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
  let now: Upload = { ...upload, failed: null };
  set(now);
  const story = now.to === "story", { content, ratio, audience } = now;
  try {
    for (const blob of now.blobs.slice(now.ids.length)) {
      const { id } = await uploadAttachment(new File([blob], "photo.jpg", { type: blob.type }), story ? "STORY_IMAGE" : "FEED_IMAGE");
      now = { ...now, ids: [...now.ids, id] };
      set(now);
    }
    if (story) await createStory({ photoId: now.ids[0], content, audience });
    else await createFeedPost({ photoIds: now.ids, content, ratio, audience });
  } catch (err) {
    const known = err instanceof ApiError && err.reason !== "NO_SERVER";
    set({ ...now, failed: known ? err.message : "인터넷 연결을 확인하고 다시 올려 주세요." });
    toastError("사진을 올리지 못했어요. 피드에서 다시 올릴 수 있어요.");
    return;
  }
  set(null);
  reloadFeeds();
  toast(story ? "스토리를 올렸어요" : "사진을 올렸어요");
}

/** 올리기 시작한다. 앞의 것이 남아 있으면 false다 */
export function startUpload(upload: Omit<Upload, "ids" | "failed" | "preview">): boolean {
  if (current) return false;
  void run({ ...upload, ids: [], failed: null, preview: URL.createObjectURL(upload.blobs[0]) });
  return true;
}
export const retryUpload = () => { if (current?.failed) void run(current); };
export const stopUpload = () => { if (current?.failed) set(null); };
