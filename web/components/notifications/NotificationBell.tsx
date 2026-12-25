"use client";

import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { Icon } from "@/components/Icon";
import { SectionFailed } from "@/components/state/AppStates";
import { clearInbox, countUnreadInbox, INBOX, loadInbox, useInbox, useOnReturn } from "@/lib/inbox";
import { useMaybeMe } from "@/lib/me";
import { NotificationList } from "./NotificationList";
import s from "./notifications.module.css";

const RECENT = 4;

/** 넓은 화면의 작은 창. 창 밖을 누르거나 Esc를 누르면 닫는다 */
function Recent({ onClose }: { onClose: () => void }) {
  const { items } = useInbox();
  return (
    <div className={s.pop} role="dialog" aria-label="알림" onClick={(e) => { if ((e.target as Element).closest("a")) onClose(); }}>
      <div className={s.recent}>
        <NotificationList title={<h2>알림</h2>} limit={RECENT} failed={(error) => <><header><h2>알림</h2></header><SectionFailed className={s.failed} message={`알림을 불러오지 못했어요. ${error}`} onRetry={loadInbox} /></>} />
      </div>
      {items?.length ? <Link href={INBOX} className={s.all}>알림 모두 보기</Link> : null}
    </div>
  );
}

/** 머리줄의 종. 읽지 않은 알림이 있으면 점을 찍는다. 넓은 화면은 최근 알림을 작은 창으로 띄우고 휴대폰은 알림 화면으로 간다. 로그인하기 전에는 없다 */
export function NotificationBell() {
  const router = useRouter(), path = usePathname(), id = useMaybeMe()?.id, { unread } = useInbox();
  const box = useRef<HTMLSpanElement>(null), bell = useRef<HTMLButtonElement>(null);
  // 연 화면을 적어 두어 다른 화면으로 옮기면 닫힌다
  const [openAt, setOpenAt] = useState<string | null>(null), open = openAt === path;
  useEffect(() => { if (id) void countUnreadInbox(); else clearInbox(); }, [id, path]);
  useOnReturn(countUnreadInbox);
  useEffect(() => {
    if (!open) return;
    const onPress = (e: PointerEvent) => { if (!box.current?.contains(e.target as Node)) setOpenAt(null); };
    const onKey = (e: KeyboardEvent) => { if (e.key === "Escape") { setOpenAt(null); bell.current?.focus(); } };
    document.addEventListener("pointerdown", onPress);
    document.addEventListener("keydown", onKey);
    return () => { document.removeEventListener("pointerdown", onPress); document.removeEventListener("keydown", onKey); };
  }, [open]);
  if (!id) return null;
  const press = () => { if (matchMedia("(max-width: 760px)").matches) router.push(INBOX); else setOpenAt(open ? null : path); };
  return (
    <span className={s.box} ref={box}>
      <button ref={bell} type="button" className={`hit ${s.bell}`} data-new={unread ? "" : undefined} aria-label={unread ? `알림, 읽지 않은 알림 ${unread}개` : "알림"} aria-expanded={open} onClick={press}><Icon name="bell" /></button>
      {open ? <Recent onClose={() => setOpenAt(null)} /> : null}
    </span>
  );
}
