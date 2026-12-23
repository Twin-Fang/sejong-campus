"use client";

import { useRouter } from "next/navigation";
import { useCallback, useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { ApiError, getAdminCampusEvents, type AdminCampusEvent } from "@/lib/api";
import a from "../admin.module.css";
import s from "./campus.module.css";
import { EventRow } from "./EventRow";

export default function CampusEventsPage() {
  const router = useRouter();
  const [events, setEvents] = useState<AdminCampusEvent[] | null>(null);
  const [error, setError] = useState("");
  const toLogin = useCallback(() => router.replace("/admin/login"), [router]);

  const load = useCallback(() => getAdminCampusEvents().then(
    (rows) => { setEvents(rows); setError(""); },
    (err) => {
      if (err instanceof ApiError && err.status === 401) return toLogin();
      setError(err instanceof ApiError ? err.message : "지금은 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    },
  ), [toLogin]);
  useEffect(() => { void load(); }, [load]);

  return (
    <>
      <h1 className={a.title}>지도 행사</h1>
      <p className={s.lead}>공지에서 찾은 행사예요. 관심 지도와 홈에 보일 행사와 건물을 정해요.</p>
      {error ? (
        <div role="alert"><p>{error}</p><Button onClick={() => void load()}>다시 시도하기</Button></div>
      ) : !events ? (
        <p role="status">불러오고 있어요</p>
      ) : !events.length ? (
        <p>다가오는 행사를 찾으면 여기에 모여요</p>
      ) : (
        <ul className={s.list}>
          {events.map((event) => (
            <EventRow key={event.notice.id} event={event} onUnauthorized={toLogin}
              onSaved={(next) => setEvents((now) => now!.map((e) => (e.notice.id === next.notice.id ? next : e)))} />
          ))}
        </ul>
      )}
    </>
  );
}
