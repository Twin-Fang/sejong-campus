"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { Cover } from "@/components/emoticon/Cover";
import s from "@/components/emoticon/emoticon.module.css";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getEmoticonPacks, type EmoticonPackSummary, type EmoticonSort } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";
import { EMOTICONS } from "@/lib/emoticon";

const SORTS: { value: EmoticonSort; label: string }[] = [{ value: "NEW", label: "새로 나온 순서" }, { value: "POPULAR", label: "많이 받은 순서" }];

function Packs({ sort }: { sort: EmoticonSort }) {
  const [packs, setPacks] = useState<EmoticonPackSummary[] | null>(null), [total, setTotal] = useState(0), [page, setPage] = useState(0), [error, setError] = useState(""), [busy, setBusy] = useState(false);
  useEffect(() => {
    let alive = true;
    getEmoticonPacks(sort, 0).then((found) => { if (alive) { setPacks(found.content); setTotal(found.page.totalElements); } }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, [sort]);
  async function more() {
    setBusy(true);
    // 그사이 새 묶음이 나와 한 칸씩 밀렸으면 같은 것이 또 올 수 있다
    await attempt(async () => { const found = await getEmoticonPacks(sort, page + 1); setPacks((now) => [...new Map([...now ?? [], ...found.content].map((it) => [it.id, it])).values()]); setTotal(found.page.totalElements); setPage(page + 1); });
    setBusy(false);
  }
  if (error) return <SectionFailed className={c.none} message={`이모티콘을 불러오지 못했어요. ${error}`} />;
  if (!packs) return <Waiting><ul className={s.wall}>{THREE.map((i) => <li key={i}><Skeleton w="100%" h="180px" radius="16" /></li>)}</ul></Waiting>;
  if (!packs.length) return <p className={c.none}>직접 그린 이모티콘을 첫 번째로 올려 보세요.</p>;
  return (
    <>
      <ul className={s.wall}>
        {packs.map((it) => (
          <li key={it.id}>
            <Link href={`${EMOTICONS}/${it.id}`} className={s.card}>
              <Cover url={it.coverUrl} />
              <strong>{it.name}</strong>
              <small>{it.maker}</small>
              {it.defaultPack || it.received ? <small><b>{it.defaultPack ? "기본 이모티콘" : "받았어요"}</b></small> : null}
            </Link>
          </li>
        ))}
      </ul>
      {packs.length < total ? <p className={s.more}><Button disabled={busy} onClick={() => void more()}>더 보기</Button></p> : null}
    </>
  );
}

function Emoticons() {
  const params = useSearchParams(), router = useRouter(), sort = params.get("sort") === "POPULAR" ? "POPULAR" : "NEW";
  // 한 번 본 순서는 지우지 않고 가려 둔다. 다시 골랐을 때 새로 받지 않고 "더 보기"로 받은 것도 남는다
  const [seen, setSeen] = useState<EmoticonSort[]>([sort]);
  if (!seen.includes(sort)) setSeen([...seen, sort]);
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} />
      <header className={c.head}>
        <h1>이모티콘 받기</h1>
        <Link href={`${EMOTICONS}/mine`} className={s.link}>내 이모티콘</Link>
        <Link href={`${EMOTICONS}/new`} className={c.write}><Icon name="pen" size={20} />이모티콘 만들기</Link>
      </header>
      <p className={s.about}>마음에 드는 이모티콘을 받아 채팅에서 보내 보세요.</p>
      <div className={c.chips} role="group" aria-label="보는 순서">{SORTS.map((it) => <Chip key={it.value} selected={sort === it.value} onClick={() => router.replace(it.value === "NEW" ? EMOTICONS : `${EMOTICONS}?sort=${it.value}`, { scroll: false })}>{it.label}</Chip>)}</div>
      {seen.map((it) => <div key={it} hidden={it !== sort}><Packs sort={it} /></div>)}
    </div>
  );
}

export default function EmoticonsPage() {
  return <Suspense><Emoticons /></Suspense>;
}
