// 방금 올린 글. 글쓰기 화면에서 글 화면으로 메모리로만 넘긴다.
let posted: string | null = null;
export function markPosted<T extends { id: string }>(created: T): T {
  posted = created.id;
  return created;
}
export const isPosted = (id: string) => posted === id;
/** 방금 올린 글이면 한 번만 true다. */
export function takePosted(id: string): boolean {
  if (posted !== id) return false;
  posted = null;
  return true;
}
