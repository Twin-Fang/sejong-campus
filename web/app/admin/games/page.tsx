"use client";

import { SegmentedControl } from "@mantine/core";
import { useState } from "react";
import { Foods } from "./Foods";
import { Games } from "./Games";

/** 미니게임: 게임과 방, 점심 메뉴의 음식 */
export default function AdminGamesPage() {
  const [tab, setTab] = useState("games");
  return (
    <>
      <SegmentedControl aria-label="미니게임에서 볼 것" mb="md" value={tab} onChange={setTab} data={[{ value: "games", label: "게임과 방" }, { value: "foods", label: "점심 메뉴" }]} />
      {tab === "games" ? <Games /> : <Foods />}
    </>
  );
}
