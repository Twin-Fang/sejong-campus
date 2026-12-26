"use client";

import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { addBannerClick, addBannerImpression, getBanners, type BannerItem, type BannerPlace } from "@/lib/api";
import { BannerFace, bannerProps } from "./Banner";
import s from "./banner.module.css";

const HALF = 0.5;

/** 배너 자리 하나. 여럿이면 손으로 넘기고 저절로 넘어가지 않는다. 걸린 것이 없거나 받지 못하면 아무것도 그리지 않는다 */
export function BannerSlot({ place }: { place: BannerPlace }) {
  const [banners, setBanners] = useState<BannerItem[]>([]), [at, setAt] = useState(0), track = useRef<HTMLUListElement>(null);
  useEffect(() => { getBanners(place).then(setBanners, () => {}); }, [place]);
  // 절반 넘게 보이면 그 배너를 한 번 센다. 넘겨서 가려진 것은 보일 때 센다. 횟수를 못 세도 화면은 그대로 쓴다
  useEffect(() => {
    const slides = [...(track.current?.children ?? [])], counted = new Set<number>();
    const seen = new IntersectionObserver((entries) => {
      for (const entry of entries) {
        if (!entry.isIntersecting) continue;
        const index = slides.indexOf(entry.target);
        setAt(index);
        if (counted.has(index)) continue;
        counted.add(index);
        addBannerImpression(banners[index].id).catch(() => {});
      }
    }, { threshold: HALF });
    slides.forEach((slide) => seen.observe(slide));
    return () => seen.disconnect();
  }, [banners]);
  if (!banners.length) return null;
  const many = banners.length > 1;
  const next = () => { const el = track.current!; el.scrollTo({ left: el.clientWidth * ((at + 1) % banners.length) }); };
  return (
    <section className={place === "HOME" ? s.home : s.promotions} aria-label="새 소식">
      <div className={s.slot} data-many={many || undefined}>
        <ul className={s.track} ref={track}>
          {banners.map((it) => {
            const click = () => { addBannerClick(it.id).catch(() => {}); };
            return (
              <li key={it.id}>
                {it.url.startsWith("/") ? <Link href={it.url} {...bannerProps(it)} onClick={click}><BannerFace banner={it} /></Link>
                  : <a href={it.url} target="_blank" rel="noopener noreferrer" {...bannerProps(it)} onClick={click}><BannerFace banner={it} /></a>}
              </li>
            );
          })}
        </ul>
        {many ? <button type="button" className={s.next} aria-label={`다음 배너 보기, ${banners.length}개 가운데 ${at + 1}번째`} onClick={next}><span>{at + 1}/{banners.length}</span></button> : null}
      </div>
    </section>
  );
}
