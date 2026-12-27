"use client";

import { Button, Select, TextInput } from "@mantine/core";
import { useState } from "react";
import { getAdminShopAreas, getAdminShopDeals } from "@/lib/api";
import m from "../members/members.module.css";
import { useLoad } from "../useLoad";
import { DealModal } from "./DealModal";
import { DealTable } from "./DealTable";

const OTHERS = "OTHERS";

/** 모든 단체의 제휴 */
export function Deals() {
  const { data: deals, error, reload } = useLoad(getAdminShopDeals), { data: areas } = useLoad(getAdminShopAreas), [query, setQuery] = useState(""), [area, setArea] = useState<string | null>(null), [adding, setAdding] = useState(false);
  if (error) return <p role="alert">{error}</p>;
  if (!deals) return <p role="status">불러오고 있어요</p>;
  const shown = deals.filter((it) => (!area || (area === OTHERS ? !it.shop : it.shop?.areaId === area)) && `${it.name} ${it.account.name}`.includes(query.trim()));
  return (
    <>
      <div className={m.chips} style={{ marginTop: 16 }}>
        <TextInput aria-label="검색어나 단체 이름으로 찾기" placeholder="매장의 검색어나 단체 이름" value={query} onChange={(e) => setQuery(e.target.value)} />
        <Select aria-label="구역" placeholder="모든 구역" clearable data={[...(areas ?? []).map(({ id, name }) => ({ value: id, label: name })), { value: OTHERS, label: "그 밖의 제휴" }]} value={area} onChange={setArea} />
        <Button onClick={() => setAdding(true)}>제휴 넣기</Button>
      </div>
      <p className={m.count} role="status">모두 {shown.length}개</p>
      {shown.length ? <DealTable deals={shown} areas={areas ?? []} onChange={() => void reload()} /> : <p className={m.empty}>맞는 제휴가 없어요</p>}
      {adding ? <DealModal deal={null} areas={areas ?? []} onClose={() => setAdding(false)} onDone={() => void reload()} /> : null}
    </>
  );
}
