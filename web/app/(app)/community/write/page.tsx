"use client";

import { useSearchParams } from "next/navigation";
import { Suspense } from "react";
import { PostForm } from "@/components/community/PostForm";

function Write() {
  const params = useSearchParams();
  return <PostForm boardId={params.get("board")} space={params.get("space")} />;
}
export default function WritePage() {
  return <Suspense><Write /></Suspense>;
}
