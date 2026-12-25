"use client";

import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import s from "@/components/inquiry/inquiry.module.css";
import { MenuSheet } from "@/components/me/MeMenu";
import { INQUIRIES, NEW_INQUIRY } from "@/components/me/views";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getInquiries, type Inquiry, type Paged } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { stateLabel, typeLabel } from "@/lib/inquiry";
import { md } from "@/lib/notice";
import { toastError } from "@/lib/toast";
import { seoulTime } from "@/lib/when";
import { GROUPS, InquiryFrame } from "./InquiryFrame";

const PAGE = 20;

function Rows({ inquiries }: { inquiries: Inquiry[] }) {
  return (
    <ul className={`${c.rows} ${s.list}`}>
      {inquiries.map((it) => (
        <li key={it.id}>
          <Link href={`${INQUIRIES}/${it.id}`} className={c.row}>
            <strong>{it.content}</strong>
            <span className={c.meta}><span>{typeLabel(it.type)} · {md(seoulTime(it.createdAt))}</span><em className={ui.state} data-on={it.answer ? "" : undefined}>{stateLabel(it)}</em></span>
          </Link>
        </li>
      ))}
    </ul>
  );
}

export default function InquiriesPage() {
  const title = useRef<HTMLHeadingElement>(null);
  const [found, setFound] = useState<Paged<Inquiry> | null>(null), [error, setError] = useState(""), [busy, setBusy] = useState(false);
  useEffect(() => {
    let alive = true;
    getInquiries(PAGE).then((page) => { if (alive) setFound(page); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, []);
  async function more(count: number) {
    setBusy(true);
    await getInquiries(count + PAGE).then(setFound, (err) => toastError(reasonOf(err)));
    setBusy(false);
  }
  if (error) return <LoadFailed title="문의를 불러오지 못했어요" desc={error} />;
  return (
    <InquiryFrame current="inquiries">
      <MenuSheet groups={GROUPS} current="inquiries" title="내 문의" titleRef={title} />
      {!found ? <Waiting><ul className={`${c.rows} ${s.list}`}>{THREE.map((i) => <li key={i} className={c.row}><strong><Skeleton w="80%" /></strong><span className={c.meta}><Skeleton w="8em" /></span></li>)}</ul></Waiting>
        : found.content.length ? (
          <>
            <Rows inquiries={found.content} />
            {found.content.length < found.page.totalElements ? <p className={s.center}><Button disabled={busy} onClick={() => void more(found.content.length)}>더 보기</Button></p> : null}
          </>
        ) : <div className={c.none}><p>보낸 문의와 답변이 여기에 모여요.</p><Link href={NEW_INQUIRY} className={ui.btn}>문의하기</Link></div>}
    </InquiryFrame>
  );
}
