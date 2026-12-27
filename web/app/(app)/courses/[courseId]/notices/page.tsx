"use client";

import { use } from "react";
import { PostList } from "@/components/course/PostList";

export default function CourseNoticesPage({ params }: { params: Promise<{ courseId: string }> }) {
  return <PostList courseId={use(params).courseId} kind="NOTICE" />;
}
