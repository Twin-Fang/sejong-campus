"use client";

import { useState } from "react";
import ui from "@/components/ui.module.css";
import { ApiError, getPermit, SCHOOL_LOGIN_REQUIRED, type Reservation } from "@/lib/api";
import { toastError } from "@/lib/toast";
import s from "./classroom.module.css";

const REVOKE_MS = 1000;

function save(pdf: Blob, number: string) {
  const link = document.createElement("a");
  link.href = URL.createObjectURL(pdf);
  link.download = `사용허가서_${number}.pdf`;
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), REVOKE_MS);
}

/** 보이지 않는 틀에 PDF를 띄워 인쇄 창을 연다. 틀은 인쇄 창이 읽고 있어 다음에 인쇄할 때 지운다 */
function print(pdf: Blob, number: string) {
  const old = document.querySelector<HTMLIFrameElement>("iframe[data-permit]");
  if (old) { URL.revokeObjectURL(old.src); old.remove(); }
  const frame = document.createElement("iframe");
  frame.dataset.permit = "";
  frame.className = s.printFrame;
  frame.onload = () => {
    try {
      frame.contentWindow!.focus();
      frame.contentWindow!.print();
    } catch {
      // PDF를 다른 출처로 띄우는 브라우저에서는 인쇄 창을 열 수 없다
      save(pdf, number);
      toastError("인쇄 창을 열지 못해 PDF로 저장했어요. 저장한 파일을 열어 인쇄해 주세요.");
    }
  };
  frame.src = URL.createObjectURL(pdf);
  document.body.append(frame);
}

/** 예약으로 채운 사용허가서를 인쇄하거나 저장한다. 학교가 예약을 확인하기 전에는 언제 되는지만 알린다. */
export function PermitActions({ reservation: { number, confirmed }, onDisconnected }: { reservation: Reservation; onDisconnected: () => void }) {
  const [busy, setBusy] = useState(false);
  if (!confirmed) return <p className={s.hint}>학교가 예약을 확인하면 출력할 수 있어요.</p>;
  async function run(open: (pdf: Blob, number: string) => void) {
    setBusy(true);
    try {
      open(await getPermit(number), number);
    } catch (err) {
      if (err instanceof ApiError && err.reason === SCHOOL_LOGIN_REQUIRED) return onDisconnected();
      toastError(err instanceof ApiError ? err.message : "사용허가서를 만들지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  return (
    <>
      <div className={s.permitActions}>
        <button type="button" className={`${ui.btn} ${ui.main} ${s.print}`} disabled={busy} onClick={() => void run(print)}>인쇄하기</button>
        <button type="button" className={`${ui.btn} ${s.savePdf}`} disabled={busy} onClick={() => void run(save)}>PDF 저장하기</button>
      </div>
      <p className={`${s.hint} ${s.printLater}`}>저장한 PDF를 열어 인쇄하면 돼요.</p>
    </>
  );
}
