"use client";

import Link from "next/link";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { Poster } from "@/components/studentNews/Poster";
import s from "@/components/studentNews/studentNews.module.css";
import ui from "@/components/ui.module.css";
import { getMyStudentNewsList, studentNewsPosterUrl, type MyStudentNews } from "@/lib/api";
import { hostName, MY_NEWS, NEWS, NEWS_LIST, periodText, stateOf } from "@/lib/studentNews";
import { useLoad } from "@/lib/useLoad";

function Row({ it }: { it: MyStudentNews }) {
  const { news, status, edit, uploader } = it, { label, tone, about } = stateOf(it);
  return (
    <li>
      <Link href={`${MY_NEWS}/${news.id}`}>
        <Poster src={studentNewsPosterUrl(news.id, news.posterIds[0])} alt="" />
        <span>
          <em data-tone={tone}>{label}</em><b>{news.title}</b><small>{hostName(news.host)}{uploader ? ` · ${uploader.me ? "내가" : `${uploader.name} 님이`} 올렸어요` : ""}</small>
          <small>{status === "REJECTED" || status === "HIDDEN" ? about : edit && !news.ended ? edit.reason ? "고친 내용을 돌려보냈어요" : "고친 내용을 확인하고 있어요" : periodText(news)}</small>
        </span>
      </Link>
    </li>
  );
}

/** 내 이름으로 올린 소식과 내가 운영하는 동아리, 맡은 단체의 소식 */
export default function MyStudentNewsPage() {
  const { value, error } = useLoad(getMyStudentNewsList), write = <><Icon name="plus" size={20} />소식 올리기</>;
  if (error) return <LoadFailed title="내가 올린 소식을 불러오지 못했어요" desc={error} />;
  return (
    <div className={`${s.page} ${s.narrow}`}>
      <BackLink className={`${c.back} hit`} home={NEWS_LIST} />
      <div className={s.top}><h1>내가 올린 소식</h1><div className={s.wide}><Link href={`${NEWS}/new`} className={`${ui.btn} ${ui.danger}`}>{write}</Link></div></div>
      {!value ? <Waiting><ul className={s.rows}>{THREE.map((i) => <li key={i}><a><span className={s.poster} /><span><b><Skeleton w="60%" /></b><small><Skeleton w="40%" /></small></span></a></li>)}</ul></Waiting>
        : value.length ? <ul className={s.rows}>{value.map((it) => <Row key={it.news.id} it={it} />)}</ul>
        : <div className={s.blank}><b>학생 소식을 올려 보세요</b><p>공연, 전시, 대회를 학교 학생에게 알릴 수 있어요.</p></div>}
      <Link href={`${NEWS}/new`} className={s.fab}>{write}</Link>
    </div>
  );
}
