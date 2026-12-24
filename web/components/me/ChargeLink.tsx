"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import ui from "@/components/ui.module.css";
import { getCharge } from "@/lib/api";
import c from "./credit.module.css";

/** 충전하러 가기. 관리자가 충전을 켰거나 전에 결제한 적이 있을 때만 보인다. */
export function ChargeLink() {
  const [label, setLabel] = useState("");
  useEffect(() => { getCharge().then((it) => setLabel(it.enabled ? "크레딧 충전하기" : it.payments.length ? "결제 내역 보기" : ""), () => {}); }, []);
  return label ? <Link href="/charge" className={`${ui.btn} ${ui.main} ${c.charge}`}>{label}</Link> : null;
}
