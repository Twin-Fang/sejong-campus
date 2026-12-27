"use client";

import { useSearchParams } from "next/navigation";
import { Suspense } from "react";
import { GatherForm } from "@/components/gather/GatherForm";
import { KINDS } from "@/lib/gather";

/** 공모전 화면에서 오면 종류와 제목, 마감이 채워져 있다 */
function Write() {
  const params = useSearchParams(), type = KINDS.find((it) => it.value === params.get("type"))?.value;
  return <GatherForm given={{ type, title: params.get("title") ?? undefined, until: params.get("until") ?? undefined }} />;
}

export default function GatherWritePage() {
  return <Suspense><Write /></Suspense>;
}
