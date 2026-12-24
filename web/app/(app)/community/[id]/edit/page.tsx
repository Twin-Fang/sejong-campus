"use client";

import { use, useEffect, useState } from "react";
import { PostForm } from "@/components/community/PostForm";
import { FormSkeleton } from "@/components/community/PostSkeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { getPost, type Post } from "@/lib/api";
import { reasonOf } from "@/lib/community";

export default function EditPostPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const [post, setPost] = useState<Post | null>(null), [error, setError] = useState("");
  useEffect(() => { getPost(id).then(setPost, (err) => setError(reasonOf(err))); }, [id]);
  if (error) return <LoadFailed title="글을 불러오지 못했어요" desc={error} />;
  if (!post) return <FormSkeleton />;
  return post.mine ? <PostForm post={post} /> : <Missing title="내가 쓴 글만 고칠 수 있어요" />;
}
