"use client";

import { useEffect, useState } from "react";
import { Qr } from "@/components/friend/QrCode";
import { Skeleton } from "@/components/Skeleton";
import { ApiError, getEventTicket, type EntryEvent, type EventTicket } from "@/lib/api";
import { seoulTime } from "@/lib/when";
import s from "./event.module.css";

const RENEW_AT = 0.7, RETRY_MS = 3000;

/** 현장에서 보여 주는 당첨 화면. QR은 끝나기 전에 새로 받고, 받지 못해 시간이 지나면 가린다. 화면이 가려진 동안에는 받지 않는다 */
export function Pass({ event, now, onGone }: { event: EntryEvent; now: number; /** 받았거나 순번이 넘어가 QR이 없어졌다 */ onGone: () => void }) {
  const { id, resultAt } = event, [ticket, setTicket] = useState<EventTicket | null>(null), [code, setCode] = useState<string | null>(null), [failed, setFailed] = useState(false);
  useEffect(() => {
    let alive = true, asking = false, renew: ReturnType<typeof setTimeout>, expire: ReturnType<typeof setTimeout>;
    async function load() {
      clearTimeout(renew);
      if (!alive || asking || document.visibilityState !== "visible") return;
      asking = true;
      try {
        const next = await getEventTicket(id), life = Date.parse(next.expiresAt) - Date.parse(next.serverTime);
        if (!alive) return;
        setTicket(next);
        setCode(next.code);
        setFailed(false);
        clearTimeout(expire);
        expire = setTimeout(() => setCode(null), life);
        renew = setTimeout(() => void load(), life * RENEW_AT);
      } catch (err) {
        if (!alive) return;
        if (err instanceof ApiError && err.status < 429) return onGone();
        setFailed(true);
        renew = setTimeout(() => void load(), RETRY_MS);
      } finally {
        asking = false;
      }
    }
    const again = () => void load();
    again();
    document.addEventListener("visibilitychange", again);
    window.addEventListener("online", again);
    return () => { alive = false; clearTimeout(renew); clearTimeout(expire); document.removeEventListener("visibilitychange", again); window.removeEventListener("online", again); };
  }, [id, onGone]);
  return (
    <section className={s.pass} aria-labelledby="pass-title">
      <p>{event.name}</p>
      <h1 id="pass-title">{resultAt ? "당첨됐어요" : `${event.entry!.number}번째로 신청했어요`}</h1>
      <div className={s.qr}>{code ? <Qr text={code} label="현장에서 보여 줄 QR" /> : failed ? <p role="status">연결되면 QR이 다시 나와요</p> : <Skeleton w="100%" h="100%" radius="16" />}</div>
      <strong>{ticket ? `${ticket.name} · ${ticket.department}` : <Skeleton w="9em" />}</strong>
      <p>지금 {seoulTime(now).slice(11)}:{String(new Date(now).getUTCSeconds()).padStart(2, "0")} · QR은 계속 바뀌어요</p>
    </section>
  );
}
