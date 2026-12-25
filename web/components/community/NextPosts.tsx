"use client";

import { useCallback, useEffect, useState } from "react";
import { Related } from "@/components/Related";
import { getBoards, getPopularPosts, getPosts } from "@/lib/api";
import { SPACES, topicOf } from "@/lib/community";
import { isPosted, takePosted } from "@/lib/posted";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { PostRows } from "./home/Posts";

const MAX = 3;

async function load(id: string, boardId: string, posted: boolean) {
  const board = (await getBoards()).find((b) => b.id === boardId);
  if (posted) {
    // 방금 올린 글을 빼도 세 개가 남게 하나 더 받는다
    const { content } = await getPosts({ board: boardId }, "", 0, MAX + 1);
    return { title: board && `${topicOf(board)}의 다른 글`, posts: content.filter((p) => p.id !== id).slice(0, MAX) };
  }
  const space = SPACES.find((it) => it.value === board?.space);
  return { title: space ? `${space.label} 인기 글` : "인기 글", posts: await getPopularPosts({ space: space?.value, excludeId: id }) };
}

/** 글 끝에서 같은 공간의 인기 글로 이어 준다. 방금 올린 글이면 올렸다고 알리고 같은 주제의 다른 글로 이어 준다. */
export function NextPosts({ id, boardId }: { id: string; boardId: string }) {
  const [posted] = useState(() => isPosted(id));
  const { value } = useLoad(useCallback(() => load(id, boardId, posted), [id, boardId, posted]));
  useEffect(() => { if (takePosted(id)) toast("글을 올렸어요"); }, [id]);
  return value?.title && value.posts.length ? <Related title={value.title}><PostRows posts={value.posts} /></Related> : null;
}
