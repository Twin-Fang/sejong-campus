"use client";

import { use } from "react";
import { OfficialGate } from "@/components/official/OfficialGate";
import { DealsForm } from "@/components/shop/DealForm";
import { Missing } from "@/components/state/AppStates";
import { getShopAreas } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";

/** 맡은 단체의 이름으로 제휴를 올린다 */
export default function NewDealsPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { value: areas = [] } = useLoad(getShopAreas);
  return <OfficialGate id={id}>{(account) => (account.role && account.open ? <DealsForm account={account} areas={areas} /> : <Missing title="이 단체를 맡은 학생만 올릴 수 있어요" />)}</OfficialGate>;
}
