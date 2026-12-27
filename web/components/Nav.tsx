"use client";

import Link from "next/link";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { useLayoutEffect, useRef, useState } from "react";
import { Icon, playHit } from "./Icon";
import { TabIcon } from "./TabIcon";
import { serviceOf, serviceTab, useTabDots, type Tab } from "./service";
import { EASE, useLeaveService } from "./ServiceMove";
import { useNewChat } from "@/lib/chat";
import { drawn, revealFrom } from "@/lib/reveal";
import s from "./Nav.module.css";

const STUDY: Tab = { href: "/study", label: "수업", icon: "calendar", solid: "study", also: ["/courses", "/timetable", "/registration", "/reviews", "/exams", "/classrooms"] };

/** 넓은 화면의 위쪽 메뉴와 바닥 메뉴 */
export const PLACES: Tab[] = [
  { href: "/search", label: "질문", icon: "search" },
  STUDY,
  { href: "/map", label: "지도", icon: "map", also: ["/nearby"] },
  { href: "/community", label: "커뮤니티", icon: "community" },
  { href: "/knowledge", label: "내 브레인", icon: "knowledge" },
  { href: "/me", label: "내 정보", icon: "person" },
];

/** 아래 메뉴. 앱의 하단 탭과 순서와 이름이 같다 */
const TABS: Tab[] = [
  { href: "/", label: "홈", icon: "home", solid: "home" },
  STUDY,
  { href: "/community", label: "커뮤니티", icon: "community", solid: "community" },
  { href: "/me", label: "내 정보", icon: "person", solid: "person" },
];
const ASK = "/search";

/** 그 화면 안의 자세한 화면도 같은 자리로 본다 */
export const isPlace = (path: string, href: string) => path === href || path.startsWith(`${href}/`);
export const isInPlace = (path: string, { href, also = [] }: Tab) => [href, ...also].some((it) => isPlace(path, it));
// 글을 읽고 쓰는 화면은 댓글 칸과 올리기 버튼이, 미니게임은 돌리기 버튼이, 시간표 짜기는 도구 줄이 아래에 붙는다. 서비스의 탭은 여기에 걸려도 메뉴를 보인다
const WRITING = /^\/(chat|community|market|clubs\/chat|graduate\/recruits|games)\/.|^\/timetable$|^\/nearby\/new$/;
/** 왼쪽의 뒤로 가기(60)와 사이(8). 서비스 안에서는 메뉴가 이만큼 오른쪽에 있다 */
const SHIFT = 68;

/** 새 메시지나 알림이 있는 탭에 찍는 점 */
export function NewDot({ tab }: { tab: Tab }) {
  const newChat = useNewChat(), dots = useTabDots();
  if (tab.chat ? !newChat : !dots.includes(tab.href)) return null;
  return <i className={s.new} role="img" aria-label={tab.chat ? ", 새 메시지가 있어요" : ", 새 알림이 있어요"} />;
}

/** 휴대폰(760px 이하)의 아래 메뉴. 떠 있는 유리 안에서 고른 자리의 방울이 옮겨 간다. 본체에서는 오른쪽에 질문 단추가 있고, 서비스 안에서는 메뉴가 오른쪽으로 옮겨 가며 왼쪽에 뒤로 가기 단추가 나타난다. */
export function TabBar() {
  const current = usePathname(), search = useSearchParams().toString(), router = useRouter(), leave = useLeaveService();
  const service = serviceOf(current), tabs: Tab[] = service?.tabs ?? TABS;
  const hidden = WRITING.test(current) && !service?.tabs.some((it) => it.href === current);
  // 메뉴가 바뀌면 앞의 칸을 그 자리에 잠깐 남겨 사라지게 한다. 메뉴가 없던 화면에서 왔으면 움직이지 않는다
  const [shown, setShown] = useState<{ tabs: Tab[]; hidden: boolean; before?: Tab[] }>({ tabs, hidden });
  if (shown.tabs !== tabs || shown.hidden !== hidden) setShown({ tabs, hidden, before: shown.tabs === tabs || hidden || shown.hidden ? undefined : shown.tabs });
  const cells = useRef<HTMLDivElement>(null), before = shown.before, asking = useRef(0);
  useLayoutEffect(() => {
    if (!before || matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const moved = ((before === TABS ? 0 : 1) - (tabs === TABS ? 0 : 1)) * SHIFT;
    tabs.forEach((tab, i) => {
      const cell = cells.current?.children[i], from = before.findIndex((it) => it.href === tab.href);
      if (from < 0) return void cell?.animate([{ opacity: 0 }, { opacity: 1 }], { delay: 90, duration: 180, fill: "backwards" });
      // 두 메뉴에 다 있는 칸은 앞의 메뉴에서 있던 자리에서 옮겨 온다. %는 새 칸의 폭이다
      const cellsAway = ((from + 0.5) / before.length) * tabs.length - (i + 0.5);
      cell?.animate([{ translate: `calc(${cellsAway * 100}% + ${moved}px)` }, { translate: "0px" }], { duration: 300, easing: EASE });
    });
  }, [before, tabs]);
  if (hidden) return null;
  const chosen = service ? serviceTab(service, current, search) : TABS.findIndex((t) => isInPlace(current, t));
  return (
    <nav className={s.tabs} aria-label={service ? `${service.name} 메뉴` : "주요 화면"} data-in={service ? "" : undefined}>
      <button type="button" className={`hit ${s.glass} ${s.side} ${s.back}`} aria-label="뒤로" onClick={leave}><Icon name="arrow" size={28} /></button>
      <div className={`${s.glass} ${s.pill}`} aria-hidden="true">
        {chosen < 0 ? null : <i className={s.drop} style={{ "--at": chosen, "--count": tabs.length } as React.CSSProperties}><i key={chosen} /></i>}
      </div>
      {before ? (
        <div key={before[0].href} className={`${s.cells} ${s.gone}`} data-in={before === TABS ? undefined : ""} aria-hidden="true" onAnimationEnd={() => setShown({ tabs, hidden })}>
          {before.map((t) => <span key={t.href}>{tabs.some((it) => it.href === t.href) ? null : <><TabIcon name={t.icon} solid={t.solid} on={false} />{t.label}</>}</span>)}
        </div>
      ) : null}
      <div ref={cells} className={s.cells} data-in={service ? "" : undefined}>
        {tabs.map((t, i) => (
          <Link key={t.href} href={t.href} className="hit" data-on={i === chosen ? "" : undefined} aria-current={i === chosen && current === t.href.split("?")[0] ? "page" : undefined}
            onClick={(e) => {
              playHit(e.currentTarget);
              // 보고 있는 화면의 칸을 다시 누르면 맨 위로 간다
              if (i !== chosen || current !== t.href.split("?")[0]) return;
              e.preventDefault();
              window.scrollTo({ top: 0, behavior: matchMedia("(prefers-reduced-motion: reduce)").matches ? "instant" : "smooth" });
            }}>
            <TabIcon name={t.icon} solid={t.solid} on={i === chosen} />{t.label}<NewDot tab={t} />
          </Link>
        ))}
      </div>
      <Link href={ASK} className={`hit ${s.glass} ${s.side} ${s.ask}`} aria-label="질문하기" aria-current={isPlace(current, ASK) ? "page" : undefined}
        onClick={(e) => {
          playHit(e.currentTarget);
          if (isPlace(current, ASK)) return;
          // 돋보기가 톡 커진 것이 보인 뒤에 질문 화면이 원으로 퍼진다
          e.preventDefault();
          const button = e.currentTarget, wait = matchMedia("(prefers-reduced-motion: reduce)").matches ? 0 : 180;
          clearTimeout(asking.current);
          asking.current = window.setTimeout(() => revealFrom(button, () => { router.push(ASK); return drawn(ASK); }), wait);
        }}>
        <Icon name="search" size={28} />
      </Link>
    </nav>
  );
}

export const pageClass = s.page;
