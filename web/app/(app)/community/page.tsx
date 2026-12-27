"use client";

import Link from "next/link";
import { usePathname, useSearchParams } from "next/navigation";
import { Suspense } from "react";
import { Consent } from "@/components/community/Consent";
import s from "@/components/community/community.module.css";
import { Clubs } from "@/components/community/home/Clubs";
import { Events } from "@/components/community/home/Events";
import { Gather } from "@/components/community/home/Gather";
import h from "@/components/community/home/home.module.css";
import { Market, MarketLocked } from "@/components/community/home/Market";
import { Posts } from "@/components/community/home/Posts";
import { Feed } from "@/components/feed/Feed";
import { NewPhotos } from "@/components/feed/NewPhotos";
import { Stories } from "@/components/feed/Stories";
import { Icon } from "@/components/Icon";
import ui from "@/components/ui.module.css";
import { useOwn } from "@/lib/feed";
import { useMaybeMe } from "@/lib/me";
import { COMMUNITY } from "./service";

function Invite({ title, about, href, label }: { title: string; about: string; href: string; label: string }) {
  return <section className={h.invite}><h2>{title}</h2><p>{about}</p><Link href={href} className={`${ui.btn} ${ui.main}`}>{label}</Link></section>;
}

const LoginFirst = () => <Invite title="로그인하면 커뮤니티를 쓸 수 있어요" about="세종대 학생끼리 묻고 이야기해요." href="/login" label="로그인하고 시작하기" />;

/** 커뮤니티 첫 화면. 스토리와 새 사진, 게시판, 인기 글, 최근 강의평을 보고 같이 하기, 행사, 동아리, 장터로 들어간다. 동아리는 로그인하거나 이용 규칙에 동의하기 전에도 보인다. */
function Home() {
  const me = useMaybeMe(), consented = !!me?.communityConsented;
  return (
    <div className={`${s.page} ${s.home} ${h.home}`}>
      <header className={s.head}>
        <h1>커뮤니티</h1>
        {consented ? <Link href="/community/write" className={s.write}><Icon name="pen" size={20} />글쓰기</Link> : null}
      </header>
      {consented ? <Stories /> : null}
      <div className={h.main}>
        {consented ? <><NewPhotos /><Posts /></>
          : me ? <Invite title="세종대 학생만 쓰는 커뮤니티예요" about="이용 규칙에 동의하면 글을 읽고 쓸 수 있어요." href="/community/boards" label="이용 규칙 보기" />
          : <LoginFirst />}
      </div>
      {consented ? <Gather /> : null}
      {me ? <Events /> : null}
      <Clubs always={!me} />
      {consented ? <Market /> : me ? <MarketLocked /> : null}
    </div>
  );
}

function Page() {
  const me = useMaybeMe(), isHere = usePathname() === COMMUNITY.tabs[0].href;
  const feed = useOwn(isHere, useSearchParams().get("tab") === "feed");
  if (!feed) return <Home />;
  if (!me) return <div className={`${s.page} ${h.home}`}><div className={h.main}><LoginFirst /></div></div>;
  return me.communityConsented ? <Feed /> : <Consent />;
}

// 피드는 첫 화면과 주소가 같고 ?tab=feed만 다르다
export default function CommunityPage() {
  return <Suspense><Page /></Suspense>;
}
