"use client";

/* eslint-disable @next/next/no-img-element -- 로그인 쿠키로 받는 사진이라 next/image를 쓸 수 없다 */
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { ContentMenu } from "@/components/community/ContentMenu";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { deleteShopReview, getShopReviews, type Paged, type ShopReview } from "@/lib/api";
import { ago, attempt, reasonOf } from "@/lib/community";
import { useMe } from "@/lib/me";
import { moodLabel, NEARBY } from "@/lib/shop";
import s from "./shop.module.css";

/** 한 줄 평 하나. 추천받는 중인 요청에 쓴 것은 고칠 수 없고, 지우면 요청도 그만둔다 */
export function ReviewItem({ review: it, name, onEdit, onGone }: { review: ShopReview; name: string; onEdit?: () => void; onGone: () => void }) {
  return (
    <li>
      <div><b>{it.author}</b><small>{ago(it.createdAt)}</small>{it.mine ? <em>내가 썼어요</em> : null}
        <ContentMenu target={{ kind: "shopReviews", id: it.id }} mine={it.mine} anonymous={it.anonymous} onEdit={it.requested ? undefined : onEdit} deleteDesc={it.requested ? "맛집으로 추천받기도 그만두고, 받은 추천이 사라져요. 되돌릴 수 없어요." : "사진도 함께 지워요. 되돌릴 수 없어요."} onDelete={() => deleteShopReview(it.id)} onGone={onGone} />
      </div>
      {it.hiddenReason ? <p className={s.hidden}>세종캠퍼스에서 숨겼어요. 까닭: {it.hiddenReason}</p> : null}
      <p>{it.content}</p>
      {it.photos.length ? <div className={s.shots}>{it.photos.map((photo, i) => <a key={photo.id} href={photo.url} target="_blank" rel="noopener noreferrer"><img src={photo.url} alt={`${name} 사진 ${i + 1}`} loading="lazy" /></a>)}</div> : null}
      {it.menu || it.moods.length ? <ul className={s.moods}>{it.menu ? <li>{it.menu} 추천</li> : null}{it.moods.map((mood) => <li key={mood}>{moodLabel(mood)}</li>)}</ul> : null}
    </li>
  );
}

/** 학생들의 한 줄. 커뮤니티 이용에 동의한 학생만 본다 */
export function Reviews({ shopId, name, onQuit }: { shopId: string; name: string; /** 요청에 쓴 한 줄을 지워 추천받기를 그만둔 뒤에 부른다 */ onQuit: () => void }) {
  const consented = useMe().communityConsented, router = useRouter(), write = `${NEARBY}/new?shop=${shopId}`;
  const [found, setFound] = useState<Paged<ShopReview> | null>(null), [error, setError] = useState(""), [loading, setLoading] = useState(false), [tries, setTries] = useState(0);
  useEffect(() => {
    if (!consented) return;
    let alive = true;
    getShopReviews(shopId).then((page) => { if (alive) setFound(page); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [shopId, consented, tries]);
  async function more() {
    setLoading(true);
    await attempt(async () => {
      const next = await getShopReviews(shopId, found!.page.number + 1);
      setFound((now) => ({ ...next, content: [...now!.content, ...next.content.filter((it) => !now!.content.some((old) => old.id === it.id))] }));
    });
    setLoading(false);
  }
  return (
    <section className={s.reviews}>
      <header><h2>학생들의 한 줄</h2>{found?.content.some((it) => it.mine) ? null : <Link href={write}>나도 쓰기</Link>}</header>
      {!consented ? <p className={s.none}>커뮤니티 이용 규칙에 동의하면 볼 수 있어요. &ldquo;나도 쓰기&rdquo;에서 규칙을 볼 수 있어요.</p>
        : error ? <SectionFailed className={s.none} message={`한 줄을 불러오지 못했어요. ${error}`} onRetry={() => { setError(""); setTries(tries + 1); }} />
        : !found ? <Waiting><ul>{THREE.map((i) => <li key={i}><b><Skeleton w="9em" /></b><p><Skeleton w="70%" /></p></li>)}</ul></Waiting>
        : !found.content.length ? <p className={s.none}>가 봤다면 첫 한 줄을 써 보세요.</p> : (
          <ul>
            {/* 차단하면 그 학생의 다른 한 줄도 사라지므로 다시 받는다 */}
            {found.content.map((it) => <ReviewItem key={it.id} review={it} name={name} onEdit={() => router.push(write)} onGone={() => { setFound(null); setTries(tries + 1); if (it.mine && it.requested) onQuit(); }} />)}
          </ul>
        )}
      {found && found.page.number + 1 < found.page.totalPages ? <div className={s.loadMore}><Button disabled={loading} onClick={() => void more()}>한 줄 더 보기</Button></div> : null}
    </section>
  );
}
