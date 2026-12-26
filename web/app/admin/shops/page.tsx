"use client";

import { SegmentedControl } from "@mantine/core";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, type ReactNode } from "react";
import { Areas } from "./Areas";
import { Deals } from "./Deals";
import { HOME } from "./labels";
import { Reports } from "./Reports";
import { Requests } from "./Requests";
import { Shops } from "./Shops";

const TABS: { value: string; label: string; body: ReactNode }[] = [{ value: "shops", label: "가게", body: <Shops /> }, { value: "requests", label: "등록 요청", body: <Requests /> }, { value: "deals", label: "제휴", body: <Deals /> }, { value: "reports", label: "신고", body: <Reports /> }, { value: "areas", label: "구역", body: <Areas /> }];

function AdminShops() {
  const asked = useSearchParams().get("tab"), router = useRouter(), tab = TABS.find((it) => it.value === asked) ?? TABS[0];
  return <><SegmentedControl aria-label="학교 주변에서 볼 것" value={tab.value} onChange={(next) => router.replace(`${HOME}?tab=${next}`)} data={TABS.map(({ value, label }) => ({ value, label }))} />{tab.body}</>;
}

/** 학교 주변: 가게, 등록 요청, 제휴, 신고, 구역 */
export default function AdminShopsPage() {
  return <Suspense><AdminShops /></Suspense>;
}
