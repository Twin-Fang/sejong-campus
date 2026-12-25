"use client";

import Link from "next/link";
import s from "@/components/community/community.module.css";
import { Clubs } from "@/components/community/home/Clubs";
import h from "@/components/community/home/home.module.css";
import { Market, MarketLocked } from "@/components/community/home/Market";
import { Posts } from "@/components/community/home/Posts";
import { Icon } from "@/components/Icon";
import ui from "@/components/ui.module.css";
import { useMaybeMe } from "@/lib/me";

function Invite({ title, about, href, label }: { title: string; about: string; href: string; label: string }) {
  return <section className={h.invite}><h2>{title}</h2><p>{about}</p><Link href={href} className={`${ui.btn} ${ui.main}`}>{label}</Link></section>;
}

/** 커뮤니티 첫 화면. 인기 글과 새 글을 보고 동아리와 장터로 들어간다. 동아리는 로그인하거나 이용 규칙에 동의하기 전에도 보인다. */
export default function CommunityPage() {
  const me = useMaybeMe(), consented = !!me?.communityConsented;
  return (
    <div className={`${s.page} ${s.home} ${h.home}`}>
      <header className={s.head}>
        <h1>커뮤니티</h1>
        {consented ? <Link href="/community/write" className={s.write}><Icon name="pen" size={20} />글쓰기</Link> : null}
      </header>
      <div className={h.main}>
        {consented ? <Posts />
          : me ? <Invite title="세종대 학생만 쓰는 커뮤니티예요" about="이용 규칙에 동의하면 글을 읽고 쓸 수 있어요." href="/community/boards" label="이용 규칙 보기" />
          : <Invite title="로그인하면 커뮤니티를 쓸 수 있어요" about="세종대 학생끼리 묻고 이야기해요." href="/login" label="로그인하고 시작하기" />}
      </div>
      <Clubs always={!me} />
      {consented ? <Market /> : me ? <MarketLocked /> : null}
    </div>
  );
}
