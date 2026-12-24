"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useRef, useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE } from "@/components/Skeleton";
import { addAdClick, addAdImpression, getShowcases, type ShowcaseList } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { useMaybeMe } from "@/lib/me";
import { CATEGORIES, categoryLabel } from "@/lib/showcase";
import { Poster } from "./Poster";
import s from "./services.module.css";
import ui from "@/components/ui.module.css";

/** 광고 한 자리. 화면에 절반 넘게 보이면 노출을 한 번 센다. 횟수를 못 세도 화면은 그대로 쓴다 */
function Ad({ ad: { id, showcase } }: { ad: NonNullable<ShowcaseList["ad"]> }) {
  const ref = useRef<HTMLAnchorElement>(null);
  useEffect(() => {
    const seen = new IntersectionObserver(([entry]) => {
      if (!entry.isIntersecting) return;
      seen.disconnect();
      addAdImpression(id).catch(() => {});
    }, { threshold: 0.5 });
    seen.observe(ref.current!);
    return () => seen.disconnect();
  }, [id]);
  return (
    <Link ref={ref} href={`/services/${showcase.id}`} className={s.ad} onClick={() => { addAdClick(id).catch(() => {}); }}>
      <Poster showcase={showcase} />
      <div><span className={ui.state}>광고</span><strong>{showcase.name}</strong><p>{showcase.summary}</p></div>
    </Link>
  );
}

function Services() {
  const params = useSearchParams(), router = useRouter(), me = useMaybeMe();
  const [found, setFound] = useState<ShowcaseList | null>(null), [error, setError] = useState("");
  const category = CATEGORIES.find((it) => it.value === params.get("c"))?.value;
  useEffect(() => {
    let alive = true;
    getShowcases().then((list) => { if (alive) setFound(list); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, []);
  const show = (next?: string) => router.replace(next ? `/services?c=${next}` : "/services", { scroll: false });
  const shown = found?.showcases.filter((it) => !category || it.category === category);
  return (
    <div className={s.page}>
      <header className={c.head}>
        <h1>세종 앱 모음</h1>
        {me ? <Link href="/services/mine" className={s.mineLink}>내 신청</Link> : null}
        <Link href="/services/new" className={c.write}><Icon name="pen" size={20} />내 앱 올리기</Link>
      </header>
      <p className={s.about}>세종대 생활에 쓸 만한 앱과 웹을 모았어요. 직접 만든 것도 올려 보세요.</p>
      <div className={c.chips} role="group" aria-label="분야 고르기">
        <Chip selected={!category} onClick={() => show()}>전체</Chip>
        {CATEGORIES.map((it) => <Chip key={it.value} selected={category === it.value} onClick={() => show(it.value)}>{it.label}</Chip>)}
      </div>
      {error ? <div className={c.none}><p>서비스를 불러오지 못했어요. {error}</p><Button onClick={() => location.reload()}>다시 시도하기</Button></div>
        : !found || !shown ? <ul className={s.wall} inert>{THREE.map((i) => <li key={i}><Skeleton w="100%" h="160px" /></li>)}</ul>
        : (
          <>
            {found.ad ? <Ad ad={found.ad} /> : null}
            {shown.length ? (
              <ul className={s.wall}>
                {shown.map((it) => (
                  <li key={it.id}>
                    <Link href={`/services/${it.id}`} className={s.card}>
                      <Poster showcase={it} />
                      <strong>{it.name}</strong>
                      <small>{it.summary}</small>
                      <small>{categoryLabel(it.category)} · {it.maker}</small>
                    </Link>
                  </li>
                ))}
              </ul>
            ) : <p className={c.none}>직접 만든 서비스를 첫 번째로 알려 보세요.</p>}
          </>
        )}
    </div>
  );
}

// 고른 분야를 주소에 두어, 소개를 보고 뒤로 오면 보던 목록이 그대로다
export default function ServicesPage() {
  return <Suspense><Services /></Suspense>;
}
