"use client";

import Link from "next/link";
import { use, useEffect, useState } from "react";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { InquiryPhotos } from "@/components/inquiry/InquiryPhotos";
import s from "@/components/inquiry/inquiry.module.css";
import { INQUIRIES, NEW_INQUIRY } from "@/components/me/views";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, getInquiry, inquiryImageUrl, type Inquiry } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { stateLabel, typeLabel } from "@/lib/inquiry";
import { md } from "@/lib/notice";
import { clock, seoulTime } from "@/lib/when";
import { InquiryFrame } from "../InquiryFrame";

const at = (iso: string) => `${md(seoulTime(iso))} ${clock(iso)}`;

function Detail({ inquiry }: { inquiry: Inquiry }) {
  return (
    <>
      <em className={ui.state} data-on={inquiry.answer ? "" : undefined}>{stateLabel(inquiry)}</em>
      <h2>{typeLabel(inquiry.type)} · {at(inquiry.createdAt)}</h2>
      <p className={s.content}>{inquiry.content}</p>
      <InquiryPhotos images={inquiry.images} urlOf={(fileId) => inquiryImageUrl(inquiry.id, fileId)} />
      {inquiry.answer ? <section className={s.answer}><h3>답변</h3><p>{inquiry.answer}</p><small>{at(inquiry.answeredAt!)}</small></section> : null}
      {inquiry.answer || inquiry.status === "DONE" ? <p className={s.center}><Link href={NEW_INQUIRY} className={`${ui.btn} ${ui.link}`}>새로 문의하기</Link></p>
        : <p className={s.wait}>답변이 오면 알림으로 알려 드려요.</p>}
    </>
  );
}

/** 보낸 문의 하나. 답변 알림을 누르면 이 주소가 열린다 */
export default function InquiryPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const [found, setFound] = useState<Inquiry | null>(null), [error, setError] = useState<unknown>(null);
  useEffect(() => {
    let alive = true;
    getInquiry(id).then((inquiry) => { if (alive) { setError(null); setFound(inquiry); } }, (err) => { if (alive) setError(err); });
    return () => { alive = false; };
  }, [id]);
  // 주소가 id 모양이 아니면 서버가 400을 준다
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title="문의를 찾지 못했어요" />;
  if (error) return <LoadFailed title="문의를 불러오지 못했어요" desc={reasonOf(error)} />;
  return (
    <InquiryFrame current="inquiries">
      <article className={s.one}>
        {/* 보낸 뒤나 알림에서 와도 늘 목록으로 간다 */}
        <Link href={INQUIRIES} className={`${c.back} hit`} style={{ textDecoration: "none" }}><Icon name="arrow" size={20} />내 문의</Link>
        {found?.id === id ? <Detail inquiry={found} /> : <Waiting><Skeleton w="6em" /><h2><Skeleton w="12em" /></h2><p className={s.content}><Skeleton /><Skeleton w="60%" /></p></Waiting>}
      </article>
    </InquiryFrame>
  );
}
