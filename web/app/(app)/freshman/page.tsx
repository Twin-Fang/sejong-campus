"use client";

import Link from "next/link";
import { useState } from "react";
import { Chip } from "@/components/Chip";
import { CHECKED_ON, STAGES, TOPICS, type TipGroup } from "@/lib/freshman";
import { md } from "@/lib/notice";
import a from "../account.module.css";
import g from "../graduate/graduate.module.css";

/** 한 번에 한 묶음만 보인다. */
function Tips({ title, groups }: { title: string; groups: TipGroup[] }) {
  const [picked, setPicked] = useState(groups[0]);
  return (
    <section className={a.sec}>
      <h2>{title}</h2>
      <div className={g.pick} role="group" aria-label={`${title} 고르기`}>
        {groups.map((group) => <Chip key={group.name} selected={group === picked} onClick={() => setPicked(group)}>{group.name}</Chip>)}
      </div>
      <ul className={g.schools}>
        {picked.tips.map((tip) => (
          <li key={tip.title}>
            <h3>{tip.title}</h3>
            <p>{tip.text}</p>
            {tip.to ? <Link href={tip.to.href}>{tip.to.label}</Link> : null}
            <a href={tip.source} target="_blank" rel="noopener noreferrer" aria-label={`${tip.title} 원문 보기`}>원문 보기</a>
          </li>
        ))}
      </ul>
    </section>
  );
}

/** 신입생 안내: 시기별 할 일과 주제별 팁. 글은 lib/freshman.ts에 있다. */
export default function FreshmanPage() {
  return (
    <div className={`${a.page} ${g.page}`}>
      <h1>신입생 꿀팁</h1>
      <p className={a.sub}>세종대 누리집에서 {CHECKED_ON.slice(0, 4)}년 {md(CHECKED_ON)}에 확인한 내용이에요. 학과와 입학 연도에 따라 다를 수 있으니 원문을 함께 확인해 주세요.</p>
      <Tips title="시기별 할 일" groups={STAGES} />
      <Tips title="주제별 팁" groups={TOPICS} />
    </div>
  );
}
