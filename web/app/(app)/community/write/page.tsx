"use client";

import { useSearchParams } from "next/navigation";
import { Suspense } from "react";
import { PostForm } from "@/components/community/PostForm";

function Write() {
  return <PostForm boardId={useSearchParams().get("board")} />;
}
export default function WritePage() {
  return <Suspense><Write /></Suspense>;
}
