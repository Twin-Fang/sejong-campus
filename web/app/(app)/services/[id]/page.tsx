"use client";

import { use, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { PostSkeleton } from "@/components/community/PostSkeleton";
import m from "@/components/market/market.module.css";
import { Skeleton } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, getShowcase, type Showcase } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { categoryLabel } from "@/lib/showcase";
import { Poster } from "../Poster";
import s from "../services.module.css";

export default function ServicePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const [found, setFound] = useState<Showcase | null>(null), [error, setError] = useState<unknown>(null);
  useEffect(() => {
    let alive = true;
    getShowcase(id).then((showcase) => { if (alive) setFound(showcase); }, (err) => { if (alive) setError(err); });
    return () => { alive = false; };
  }, [id]);
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title="서비스를 찾지 못했어요" />;
  if (error) return <LoadFailed title="서비스를 불러오지 못했어요" desc={reasonOf(error)} />;
  if (!found) return <PostSkeleton facts={1} top={<Skeleton h="auto" radius="16" style={{ aspectRatio: "4 / 3", marginTop: 12 }} />} />;
  const links = [{ href: found.webUrl, label: "웹에서 열기" }, { href: found.appUrl, label: "앱 받기" }].filter((it) => it.href);
  return (
    <div className={c.post}>
      <BackLink className={`${c.back} hit`} />
      <article>
        <Poster showcase={found} className={s.hero} />
        <p className={c.board}>{categoryLabel(found.category)}</p>
        <h1>{found.name}</h1>
        <p className={c.author}>{found.summary}</p>
        <dl className={m.facts}><div><dt>만든 팀</dt><dd>{found.maker}</dd></div></dl>
        <p className={c.content}>{found.description}</p>
      </article>
      <div className={`${c.dock} ${s.dock}`}>
        {links.map((it, i) => <a key={it.label} href={it.href!} target="_blank" rel="noopener noreferrer" className={`${ui.btn} ${i ? "" : ui.main}`}>{it.label}</a>)}
      </div>
    </div>
  );
}
