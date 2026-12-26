"use client";

import Link from "next/link";
import { use } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import ui from "@/components/ui.module.css";
import s from "../../../clubs.module.css";
import { ClubRowsSkeleton } from "../../../ClubSkeleton";
import { ManagedClub } from "../ManagedClub";
import { PostList } from "../PostList";

export default function PostsPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), base = `/clubs/${id}`;
  return (
    <ManagedClub id={id} waiting={<ClubRowsSkeleton />}>
      {(club, setClub) => (
        <div className={s.page}>
          <BackLink className={`${c.back} hit`} home={`${base}/manage`} />
          <h1>소개와 소식</h1>
          <section className={s.section}>
            <h2>소개</h2>
            <p className={s.note}>{club.summary ?? "한 줄 소개를 적으면 동아리 목록에 보여요."}</p>
            <div className={s.acts}><Link href={`${base}/manage/introduction`} className={ui.btn}>소개 고치기</Link><Link href={base} className={ui.btn}>학생이 보는 화면</Link></div>
          </section>
          <section className={s.section}>
            <h2>소식</h2>
            <PostList club={club} setClub={setClub} type="NEWS" />
          </section>
        </div>
      )}
    </ManagedClub>
  );
}
