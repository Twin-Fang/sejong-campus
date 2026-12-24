"use client";

import { useRouter } from "next/navigation";
import { use, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Comments } from "@/components/community/Comments";
import { ContentMenu } from "@/components/community/ContentMenu";
import c from "@/components/community/community.module.css";
import { PostSkeleton } from "@/components/community/PostSkeleton";
import s from "@/components/market/market.module.css";
import { Skeleton } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, deleteMarketItem, getComments, getMarketItem, putSaleStatus, type Comment, type MarketDetail, type SaleStatus } from "@/lib/api";
import { ago, attempt, reasonOf } from "@/lib/community";
import { CONDITIONS, labelOf, priceText, STATUSES } from "@/lib/market";
import { toast } from "@/lib/toast";

export default function MarketItemPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), router = useRouter();
  const [found, setFound] = useState<{ detail: MarketDetail; comments: Comment[] } | null>(null), [error, setError] = useState<unknown>(null);
  const [saving, setSaving] = useState(false);
  useEffect(() => {
    let alive = true;
    Promise.all([getMarketItem(id), getComments(id)]).then(([detail, comments]) => { if (alive) setFound({ detail, comments }); }, (err) => { if (alive) setError(err); });
    return () => { alive = false; };
  }, [id]);
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title="책을 찾지 못했어요" />;
  if (error) return <LoadFailed title="책을 불러오지 못했어요" desc={reasonOf(error)} />;
  if (!found) return <PostSkeleton facts={4} top={<ul className={s.photos}><li><Skeleton h="100%" radius="16" /></li><li><Skeleton h="100%" radius="16" /></li></ul>} />;
  const { detail, comments } = found, { item, content, mine, images } = detail;

  async function change(status: SaleStatus) {
    if (saving || status === item.status) return;
    setSaving(true);
    if (await attempt(() => putSaleStatus(id, status))) {
      setFound({ comments, detail: { ...detail, item: { ...item, status } } });
      toast(`거래 상태를 바꿨어요: ${labelOf(STATUSES, status)}`);
    }
    setSaving(false);
  }
  return (
    <div className={c.post}>
      <div className={c.postTop}>
        <BackLink className={`${c.back} hit`} />
        <ContentMenu target={{ kind: "posts", id }} mine={mine} anonymous={false} onEdit={() => router.push(`/market/${id}/edit`)} onGone={() => router.replace("/market")} onDelete={() => deleteMarketItem(id)} />
      </div>
      <article>
        {images.length ? (
          <ul className={s.photos} aria-label="책 사진">
            {/* eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */}
            {images.map((it, i) => <li key={it.id}><a href={it.url} target="_blank" rel="noopener noreferrer"><img src={it.url} alt={`${item.title} 사진 ${i + 1}`} width={280} height={280} /></a></li>)}
          </ul>
        ) : null}
        <p className={c.board}>{labelOf(STATUSES, item.status)}</p>
        <h1>{item.title}</h1>
        <p className={s.big}>{priceText(item.price)}</p>
        <dl className={s.facts}>
          {item.course ? <div><dt>과목</dt><dd>{item.course}</dd></div> : null}
          <div><dt>책 상태</dt><dd>{labelOf(CONDITIONS, item.condition)}</dd></div>
          <div><dt>만날 곳</dt><dd>{item.place}</dd></div>
          <div><dt>판매자</dt><dd>{item.author} · {ago(item.createdAt)}</dd></div>
        </dl>
        <p className={c.content}>{content}</p>
        {mine ? (
          <section className={s.status}>
            <h2>거래 상태</h2>
            <div className={c.seg} role="group" aria-label="거래 상태 바꾸기">
              {STATUSES.map((it) => <button key={it.value} type="button" aria-pressed={it.value === item.status} disabled={saving} onClick={() => change(it.value)}>{it.label}</button>)}
            </div>
          </section>
        ) : <p className={s.tip}>사고 싶으면 댓글로 물어보세요. 전화번호나 계좌번호는 댓글에 적지 말고, 만나서 책을 확인한 뒤 거래하세요.</p>}
      </article>
      <Comments postId={id} first={comments} />
    </div>
  );
}
