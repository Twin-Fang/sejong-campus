"use client";

import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { Icon, playHit, type IconName } from "./Icon";
import { serviceOf, serviceTab, type Service } from "./service";
import { useNewChat } from "@/lib/chat";
import { drawn, revealFrom } from "@/lib/reveal";
import s from "./Nav.module.css";

/** 넓은 화면의 위쪽 메뉴와 바닥 메뉴 */
export const PLACES: { href: string; label: string; icon: IconName }[] = [
  { href: "/search", label: "질문", icon: "search" },
  { href: "/map", label: "지도", icon: "map" },
  { href: "/community", label: "커뮤니티", icon: "chat" },
  { href: "/knowledge", label: "내 브레인", icon: "knowledge" },
  { href: "/me", label: "내 정보", icon: "person" },
];

/** 아래 메뉴. 앱의 하단 탭과 순서와 이름이 같다. 안에 든 기능의 화면(also)에서도 그 자리가 켜진다 */
const TABS: { href: string; label: string; icon: IconName; also?: string[] }[] = [
  { href: "/", label: "홈", icon: "home" },
  { href: "/study", label: "수업", icon: "calendar", also: ["/timetable", "/registration", "/reviews", "/exams", "/classrooms"] },
  { href: "/community", label: "커뮤니티", icon: "chat" },
  { href: "/me", label: "내 정보", icon: "person" },
];
const ASK = "/search";

/** 그 화면 안의 자세한 화면도 같은 자리로 본다 */
export const isPlace = (path: string, href: string) => path === href || path.startsWith(`${href}/`);
// 글을 읽고 쓰는 화면은 댓글 칸과 올리기 버튼이 아래에 붙는다. 장터의 내 거래와 채팅 목록은 메뉴로 오가는 화면이다
const WRITING = /^\/(community|market|graduate\/recruits)\/(?!(notifications|mine|chat)$)./;

/** 새 메시지가 있다는 점. 메뉴의 채팅에 붙는다 */
export const NewDot = () => <i className={s.new} role="img" aria-label=", 새 메시지가 있어요" />;

/** 휴대폰(760px 이하)의 아래 메뉴. 떠 있는 유리 안에서 고른 자리의 방울이 옮겨 가고, 질문은 오른쪽의 둥근 단추다. 서비스 안에서는 그 서비스의 메뉴이고 질문 단추가 없다. */
export function TabBar() {
  const current = usePathname(), router = useRouter();
  const newChat = useNewChat();
  if (WRITING.test(current)) return null;
  const service = serviceOf(current), tabs: Service["tabs"] = service?.tabs ?? TABS;
  const chosen = service ? serviceTab(service, current) : TABS.findIndex((t) => [t.href, ...(t.also ?? [])].some((href) => isPlace(current, href)));
  return (
    <nav className={s.tabs} aria-label={service ? `${service.name} 메뉴` : "주요 화면"} data-service-menu>
      <div key={service?.name} className={s.glass} style={{ "--count": tabs.length } as React.CSSProperties}>
        {chosen < 0 ? null : <i className={s.drop} style={{ "--at": chosen } as React.CSSProperties} aria-hidden="true"><i key={chosen} /></i>}
        {tabs.map((t, i) => (
          <Link key={t.href} href={t.href} className="hit" data-on={i === chosen ? "" : undefined} aria-current={current === t.href ? "page" : undefined} onClick={(e) => playHit(e.currentTarget)}>
            <Icon name={t.icon} size={24} />{t.label}{t.chat && newChat ? <NewDot /> : null}
          </Link>
        ))}
      </div>
      {service ? null : <Link href={ASK} className={`hit ${s.glass} ${s.ask}`} aria-label="질문하기" aria-current={isPlace(current, ASK) ? "page" : undefined}
        onClick={(e) => {
          playHit(e.currentTarget);
          if (isPlace(current, ASK)) return;
          // 돋보기에서 질문 화면이 원으로 퍼진다
          e.preventDefault();
          revealFrom(e.currentTarget, () => { router.push(ASK); return drawn(ASK); });
        }}>
        <Icon name="search" size={28} />
      </Link>}
    </nav>
  );
}

export const pageClass = s.page;
