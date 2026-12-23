"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { currentFeature, FEATURE_GROUPS } from "./features";
import { Icon } from "./Icon";
import s from "./FeatureLinks.module.css";

/** 모든 기능의 묶음과 링크. 전체 메뉴(아이콘 있음)와 바닥줄(글자만)이 같이 쓴다. 칸을 나누는 것은 쓰는 쪽이 한다 */
export function FeatureLinks({ icons = false }: { icons?: boolean }) {
  const current = currentFeature(usePathname());
  return FEATURE_GROUPS.map((g) => (
    <section key={g.title} className={s.group}>
      <h3>{g.title}</h3>
      <ul>
        {g.items.map((f) => (
          <li key={f.href}><Link href={f.href} className="hit" aria-current={f.href === current ? "page" : undefined}>{icons ? <Icon name={f.icon} /> : null}{f.label}</Link></li>
        ))}
      </ul>
    </section>
  ));
}
