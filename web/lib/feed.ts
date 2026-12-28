import { useEffect, useRef, useState, useSyncExternalStore, type RefObject } from "react";
import type { FeedAudience, FeedPost, FeedRatio, StoryGroup } from "./api";
import { reasonOf } from "./community";

export const RATIOS: { value: FeedRatio; label: string; short: string; size: number }[] = [
  { value: "PORTRAIT", label: "세로 4:5", short: "4:5", size: 4 / 5 }, { value: "SQUARE", label: "정사각형", short: "1:1", size: 1 }, { value: "LANDSCAPE", label: "가로 5:4", short: "5:4", size: 5 / 4 },
];
export const ratioOf = (ratio: FeedRatio) => RATIOS.find((it) => it.value === ratio)!.size;

const AUDIENCE_KEY = "cg_feed_audience";
/** 지난번에 고른 보일 사람 */
export const lastAudience = (): FeedAudience => (localStorage.getItem(AUDIENCE_KEY) === "FRIENDS" ? "FRIENDS" : "ALL");
export const keepAudience = (audience: FeedAudience) => localStorage.setItem(AUDIENCE_KEY, audience);

// 목록 위에 글이나 스토리가 창으로 열린다. 창에서 바꾼 것이 뒤의 목록에도 보이게 바뀐 값을 함께 쓴다
type Changes = { posts: ReadonlyMap<string, Partial<FeedPost>>; /** 지웠거나 차단해서 뺄 글, 스토리, 학생의 id */ gone: ReadonlySet<string>; seen: ReadonlySet<string>; /** 새로 올리면 는다 */ version: number };
let changes: Changes = { posts: new Map(), gone: new Set(), seen: new Set(), version: 0 };
const EMPTY = changes;
const listeners = new Set<() => void>();
const subscribe = (listener: () => void) => { listeners.add(listener); return () => { listeners.delete(listener); }; };
function change(next: Partial<Changes>): void {
  changes = { ...changes, ...next };
  listeners.forEach((listener) => listener());
}
export const patchPost = (id: string, patch: Partial<FeedPost>) => change({ posts: new Map(changes.posts).set(id, { ...changes.posts.get(id), ...patch }) });
export const markGone = (id: string) => change({ gone: new Set(changes.gone).add(id) });
export const markSeen = (storyId: string) => change({ seen: new Set(changes.seen).add(storyId) });
export const reloadFeeds = () => change({ version: changes.version + 1 });

/** 서버에서 새로 받은 글이 맞는 값이다. 차단을 푼 학생도 다시 보인다 */
export function settlePosts(posts: FeedPost[]): void {
  const next = new Map(changes.posts), gone = new Set(changes.gone);
  posts.forEach((it) => { next.delete(it.id); gone.delete(it.author.memberId); });
  change({ posts: next, gone });
}
export function settleStories(groups: StoryGroup[]): void {
  const gone = new Set(changes.gone);
  groups.forEach((it) => gone.delete(it.author.memberId));
  change({ gone });
}

/** 받은 글과 스토리에 그 뒤에 바뀐 것을 입힌다 */
export function useChanges() {
  const { posts, gone, seen, version } = useSyncExternalStore(subscribe, () => changes, () => EMPTY);
  return {
    version,
    patched: (post: FeedPost): FeedPost => ({ ...post, ...posts.get(post.id) }),
    livePosts: (found: FeedPost[]) => found.filter((it) => !gone.has(it.id) && !gone.has(it.author.memberId)).map((it) => ({ ...it, ...posts.get(it.id) })),
    liveStories: (groups: StoryGroup[]): StoryGroup[] => groups.filter((it) => !gone.has(it.author.memberId)).flatMap((group) => {
      const stories = group.stories.filter((it) => !gone.has(it.id));
      return stories.length ? [{ ...group, stories, seen: stories.every((it) => it.seen || seen.has(it.id)) }] : [];
    }),
  };
}

/** useLoad와 같고, 새로 올리면 보던 것을 둔 채 다시 받는다. load는 렌더할 때마다 바뀌지 않는 함수여야 한다 */
export function useFresh<T>(load: () => Promise<T>) {
  const { version } = useSyncExternalStore(subscribe, () => changes, () => EMPTY);
  const [value, setValue] = useState<T>(), [error, setError] = useState(""), [tries, setTries] = useState(0);
  useEffect(() => {
    let alive = true;
    load().then((found) => { if (alive) { setValue(found); setError(""); } }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [load, tries, version]);
  return { value, setValue, error: value ? "" : error, retry: () => { setError(""); setTries(tries + 1); } };
}

/** 화면 어디에 초점이 있어도 받는 단축키. 글을 적거나 위에 다른 창이 열려 있으면 받지 않는다 */
export function useKeys(root: RefObject<HTMLElement | null>, onKey: (e: KeyboardEvent) => void): void {
  const latest = useRef(onKey);
  useEffect(() => { latest.current = onKey; });
  useEffect(() => {
    const listen = (e: KeyboardEvent) => {
      if (e.altKey || e.ctrlKey || e.metaKey || (e.target as Element).closest?.("input, textarea, [role=slider]") || root.current?.querySelector("dialog[open]")) return;
      latest.current(e);
    };
    document.addEventListener("keydown", listen);
    return () => document.removeEventListener("keydown", listen);
  }, [root]);
}

/** 창이 위에 열리면 주소가 그 창의 것으로 바뀐다. 뒤에 남은 화면은 자기 주소(path)일 때의 값을 그대로 쓴다 */
export function useOwn<T>(isOwn: boolean, value: T): T {
  const [kept, setKept] = useState(value);
  if (isOwn && kept !== value) setKept(value);
  return isOwn ? value : kept;
}
