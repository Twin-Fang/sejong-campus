"use client";

import { use, useCallback } from "react";
import { OfficialGate } from "@/components/official/OfficialGate";
import { DealEditForm } from "@/components/shop/DealForm";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { getAccountDeals, getShopAreas } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";

/** 올린 제휴를 고치거나 끝난 제휴를 다시 시작한다 */
export default function EditDealPage({ params }: { params: Promise<{ id: string; dealId: string }> }) {
  const { id, dealId } = use(params), { value, error } = useLoad(useCallback(() => Promise.all([getAccountDeals(id), getShopAreas()]), [id]));
  if (error) return <LoadFailed title="제휴를 불러오지 못했어요" desc={error} />;
  const deal = value?.[0].find((it) => it.id === dealId);
  return (
    <OfficialGate id={id}>
      {(account) => (!account.role || !account.open ? <Missing title="이 단체를 맡은 학생만 고칠 수 있어요" /> : !value ? null : deal ? <DealEditForm account={account} areas={value[1]} deal={deal} /> : <Missing title="지금은 볼 수 없는 제휴예요" />)}
    </OfficialGate>
  );
}
