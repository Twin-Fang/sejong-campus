"use client";

import { useSearchParams } from "next/navigation";
import { Suspense } from "react";
import { ItemForm } from "@/components/market/ItemForm";
import { ALL_TYPES } from "@/lib/market";

function Write() {
  const asked = useSearchParams().get("type");
  return <ItemForm chosen={ALL_TYPES.find((it) => it === asked)} />;
}

// 글쓰기 메뉴에서 고른 종류를 주소로 받는다. 없으면 여기에서 먼저 묻는다
export default function MarketWritePage() {
  return <Suspense><Write /></Suspense>;
}
