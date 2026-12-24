"use client";

import { useCallback, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import s from "@/components/review/review.module.css";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { ApiError, getCharge, refundPayment, type Charge, type CreditProduct } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { openPayment } from "@/lib/toss";
import c from "./charge.module.css";

const number = (n: number) => n.toLocaleString("ko-KR");
const day = (iso: string) => new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", month: "long", day: "numeric" }).format(new Date(iso));

function stateOf(it: Charge["payments"][number]): string {
  if (it.status === "REFUNDING") return "환불을 확인하고 있어요";
  if (it.status === "REFUNDED") return `${number(it.refundAmount)}원을 환불했어요`;
  return `${number(it.credit)}크레딧`;
}

/** 크레딧 충전. 추천 상품을 먼저 골라 두고, 아래에서 결제 내역과 환불을 본다. */
export default function ChargePage() {
  const [found, setFound] = useState<Charge | null>(null);
  const [error, setError] = useState("");
  const [picked, setPicked] = useState<CreditProduct | null>(null);
  const [refunding, setRefunding] = useState<Charge["payments"][number] | null>(null);
  const [busy, setBusy] = useState(false);
  const load = useCallback(() => getCharge().then(setFound, (err) => setError(err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요.")), []);
  useEffect(() => { void load(); }, [load]);

  if (error) return <LoadFailed title="충전 화면을 불러오지 못했어요" desc={error} />;
  if (!found) return (
    <div className={s.page} aria-busy="true">
      <BackLink className={`${s.back} hit`} />
      <h1>크레딧 충전</h1>
      <Waiting>
        <p className={s.about}><Skeleton w="70%" /></p>
        <div className={c.products}>{THREE.map((i) => <Skeleton key={i} h="88px" radius="16" />)}</div>
        <div className={c.pay}><Skeleton h="56px" radius="16" /></div>
      </Waiting>
    </div>
  );
  const product = found.products.find((it) => it.code === picked) ?? found.products.find((it) => it.recommended) ?? found.products[0];

  async function pay() {
    setBusy(true);
    try {
      await openPayment(product.code);
    } catch (err) {
      // 결제창을 스스로 닫으면 알리지 않는다
      if ((err as { code?: string }).code !== "USER_CANCEL") toastError(err instanceof Error ? err.message : "결제창을 열지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  async function refund() {
    if (!refunding) return;
    setBusy(true);
    try {
      await refundPayment(refunding.id);
      toast("환불했어요. 카드사에 따라 며칠 걸릴 수 있어요.");
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 환불하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setRefunding(null);
      setBusy(false);
      void load();
    }
  }
  return (
    <div className={s.page}>
      <BackLink className={`${s.back} hit`} />
      <h1>크레딧 충전</h1>
      {found.enabled && product ? <>
        <p className={s.about}>족보를 사거나 AI에게 질문할 때 써요.</p>
        {found.test ? <p className={c.test}>지금은 시험 결제예요. 카드에서 돈이 나가지 않아요.</p> : null}
        <div className={c.products} role="group" aria-label="상품">
          {found.products.map((it) => (
            <button key={it.code} type="button" className={c.product} aria-pressed={it.code === product.code} onClick={() => setPicked(it.code)}>
              <span><b>{number(it.credit)}크레딧</b><small>{it.label}{it.recommended ? <> · <em>추천</em></> : null}</small></span><strong>{number(it.price)}원</strong>
            </button>
          ))}
        </div>
        <div className={c.pay}><Button variant="main" disabled={busy} onClick={() => void pay()}>{number(product.price)}원 결제하기</Button></div>
        <ul className={c.notice}>
          <li>충전하고 7일 안에는 쓰지 않은 크레딧만큼 바로 환불할 수 있어요.</li>
          <li>받은 크레딧을 먼저 쓰고, 산 크레딧은 나중에 써요.</li>
          <li>크레딧은 현금으로 바꾸거나 다른 학생에게 보낼 수 없어요.</li>
        </ul>
      </> : <p className={s.about}>지금은 충전할 수 없어요. 활동으로 받은 크레딧은 그대로 쓸 수 있어요.</p>}
      {found.payments.length ? (
        <section>
          <h2>결제 내역</h2>
          <ul className={s.list}>
            {found.payments.map((it) => (
              <li key={it.id}>
                <span className={s.course}><span><b>{it.label} · {number(it.amount)}원</b><small>{day(it.paidAt)} · {stateOf(it)}</small></span>
                  {it.refundableAmount ? <Button onClick={() => setRefunding(it)}>환불하기</Button> : null}</span>
              </li>
            ))}
          </ul>
        </section>
      ) : null}
      <Dialog open={!!refunding} onClose={() => setRefunding(null)} title={`${number(refunding?.refundableAmount ?? 0)}원을 환불할까요?`} actions={<>
        <Button onClick={() => setRefunding(null)}>닫기</Button>
        <Button variant="danger" disabled={busy} onClick={() => void refund()}>환불하기</Button>
      </>}>쓰지 않은 크레딧만큼 돌려드려요. 결제 하나에 한 번만 환불할 수 있어요.</Dialog>
    </div>
  );
}
