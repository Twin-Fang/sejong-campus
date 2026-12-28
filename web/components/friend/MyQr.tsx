"use client";

import { useCallback, useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Face } from "@/components/Face";
import { Skeleton } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { createFriendCode } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { useMe } from "@/lib/me";
import { share } from "@/lib/share";
import { QrCode } from "./QrCode";
import s from "./friend.module.css";

// MIN_LEFT_MS: 링크를 받은 친구가 누를 시간이 남게, 코드의 남은 시간이 이보다 적으면 새로 받는다
const MINUTE_MS = 60_000, TICK_MS = 1000, MIN_LEFT_MS = 5 * MINUTE_MS;

/** 내 QR. 코드는 10분 동안 쓸 수 있고, 5분이 지나면 새 QR로 바뀐다. 찍거나 링크를 누른 친구가 확인하면 바로 친구가 된다 */
export function MyQr() {
  const me = useMe(), [found, setFound] = useState<{ path: string; until: number } | null>(null), [error, setError] = useState(""), [now, setNow] = useState(Date.now);
  const load = useCallback(() => { createFriendCode().then(({ path, expiresAt }) => { setError(""); setNow(Date.now()); setFound({ path, until: Date.parse(expiresAt) }); }, (err) => setError(reasonOf(err))); }, []);
  useEffect(load, [load]);
  const until = found?.until;
  useEffect(() => {
    if (!until) return;
    const timer = setInterval(() => {
      setNow(Date.now());
      if (Date.now() < until - MIN_LEFT_MS) return;
      clearInterval(timer);
      load();
    }, TICK_MS);
    return () => clearInterval(timer);
  }, [until, load]);
  if (error) return <SectionFailed message={`내 QR을 만들지 못했어요. ${error}`} onRetry={load} />;
  const left = found ? Math.ceil((found.until - MIN_LEFT_MS - now) / MINUTE_MS) : 0;
  return (
    <div className={s.card}>
      <Face code={me.avatar} photo={me.photoUrl} size={64} />
      <strong>{me.name}</strong>
      {found ? <QrCode className={s.qr} path={found.path} label="친구가 찍을 내 QR" /> : <Skeleton w="228px" h="228px" radius="16" />}
      <small>{left > 1 ? `${left}분 뒤 새 QR로 바뀌어요` : "곧 새 QR로 바뀌어요"}</small>
      <Button variant="main" disabled={!found} onClick={() => found && void share(location.origin + found.path, "지금은 공유하지 못했어요. 잠시 뒤 다시 시도해 주세요.", "세종캠퍼스 친구 추가 링크예요. 5분 안에 눌러 주세요.")}>다른 앱으로 공유하기</Button>
    </div>
  );
}
