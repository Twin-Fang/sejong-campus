"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import s from "@/components/review/review.module.css";
import ui from "@/components/ui.module.css";
import { ApiError, confirmPayment, getMe } from "@/lib/api";
import { useSetMe } from "@/lib/me";

type Result = { title: string; desc: string };

// 결제창은 성공하면 paymentKey, orderId, amount를, 실패하면 code와 message를 주소에 붙여 보낸다
async function finish(query: URLSearchParams): Promise<Result> {
  const paymentKey = query.get("paymentKey"), orderId = query.get("orderId"), amount = Number(query.get("amount"));
  if (!paymentKey || !orderId || !amount) {
    return { title: "결제를 마치지 못했어요", desc: query.get("code") === "PAY_PROCESS_CANCELED" ? "결제를 그만뒀어요. 돈은 나가지 않았어요." : "돈은 나가지 않았어요. 다른 카드로 다시 시도해 주세요." };
  }
  try {
    await confirmPayment({ orderId, paymentKey, amount });
    return { title: "크레딧을 충전했어요", desc: "바로 쓸 수 있어요." };
  } catch (err) {
    return err instanceof ApiError && err.status === 503
      ? { title: "결제를 확인하고 있어요", desc: err.message }
      : { title: "결제를 마치지 못했어요", desc: err instanceof ApiError ? err.message : "잠시 뒤 결제 내역을 확인해 주세요." };
  }
}

/** 결제창에서 돌아온 화면. 서버가 결제를 승인하고 크레딧을 준다. 새로 고쳐도 한 번만 충전된다. */
export default function ChargeDonePage() {
  const setMe = useSetMe();
  const [result, setResult] = useState<Result | null>(null);
  useEffect(() => {
    let alive = true;
    void finish(new URLSearchParams(location.search)).then((found) => {
      if (alive) setResult(found);
      getMe().then((me) => { if (alive && me) setMe(me); }, () => {});
    });
    return () => { alive = false; };
  }, [setMe]);
  return (
    <div className={s.page} aria-busy={!result}>
      <h1>{result?.title ?? "결제를 확인하고 있어요"}</h1>
      <p className={s.about} role="status">{result?.desc ?? "이 화면을 닫지 말고 잠시 기다려 주세요."}</p>
      {result ? <Link href="/me#credit" className={`${ui.btn} ${ui.main} ${s.go}`}>내 크레딧 보기</Link> : null}
    </div>
  );
}
