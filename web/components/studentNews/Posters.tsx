"use client";

import { useEffect, useRef, useState } from "react";
import { Icon } from "@/components/Icon";
import { studentNewsPosterUrl, type StudentNews } from "@/lib/api";
import { Poster } from "./Poster";
import s from "./studentNews.module.css";

function Viewer({ urls, title, at, onAt, onClose }: { urls: string[]; title: string; at: number; onAt: (at: number) => void; onClose: () => void }) {
  const ref = useRef<HTMLDialogElement>(null);
  useEffect(() => { if (!ref.current?.open) ref.current?.showModal(); }, []);
  const step = (by: number) => { if (urls[at + by]) onAt(at + by); };
  return (
    <dialog ref={ref} className={s.viewer} aria-label="포스터 크게 보기" onClose={onClose} onKeyDown={(e) => { if (e.key === "ArrowLeft") step(-1); if (e.key === "ArrowRight") step(1); }}>
      <header>
        <button type="button" aria-label="닫기" onClick={onClose}><Icon name="no" /></button>
        <b>{at + 1}/{urls.length}</b>
        {urls.length > 1 ? <><button type="button" aria-label="앞 포스터" disabled={at === 0} onClick={() => step(-1)}><Icon name="left" /></button><button type="button" aria-label="다음 포스터" disabled={at === urls.length - 1} onClick={() => step(1)}><Icon name="next" /></button></> : null}
      </header>
      {/* eslint-disable-next-line @next/next/no-img-element -- 로그인 쿠키로 받는 그림이라 next/image를 쓸 수 없다 */}
      <img src={urls[at]} alt={`${title} 포스터 ${at + 1}`} />
    </dialog>
  );
}

/** 포스터를 옆으로 넘기고, 누르면 크게 본다. 넓은 화면에서는 아래의 작은 그림으로도 고른다 */
export function Posters({ news: { id, posterIds, title } }: { news: StudentNews }) {
  const [at, setAt] = useState(0), [viewing, setViewing] = useState(false), track = useRef<HTMLUListElement>(null), timer = useRef<ReturnType<typeof setTimeout>>(undefined);
  const urls = posterIds.map((it) => studentNewsPosterUrl(id, it));
  useEffect(() => {
    const el = track.current;
    if (el && Math.round(el.scrollLeft / el.clientWidth) !== at) el.scrollTo({ left: at * el.clientWidth });
  }, [at]);
  function settle({ currentTarget: el }: React.UIEvent<HTMLUListElement>) {
    clearTimeout(timer.current);
    timer.current = setTimeout(() => setAt(Math.round(el.scrollLeft / el.clientWidth)), 120);
  }
  return (
    <div className={s.posters}>
      <ul ref={track} className={s.track} onScroll={settle}>
        {urls.map((url, i) => <li key={url}><button type="button" aria-label={`포스터 ${i + 1} 크게 보기`} tabIndex={i === at ? undefined : -1} onClick={() => setViewing(true)}><Poster src={url} alt={`${title} 포스터 ${i + 1}`} lazy={i > 0} /></button></li>)}
      </ul>
      {urls.length > 1 ? (
        <>
          <span className={s.number} aria-label={`포스터 ${urls.length}장 가운데 ${at + 1}번째`}>{at + 1}/{urls.length}</span>
          <ul className={s.thumbs}>{urls.map((url, i) => <li key={url}><button type="button" aria-pressed={i === at} aria-label={`포스터 ${i + 1} 보기`} onClick={() => setAt(i)}><Poster src={url} alt="" /></button></li>)}</ul>
        </>
      ) : null}
      {viewing ? <Viewer urls={urls} title={title} at={at} onAt={setAt} onClose={() => setViewing(false)} /> : null}
    </div>
  );
}
