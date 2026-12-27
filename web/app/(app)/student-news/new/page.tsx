"use client";

import { useSearchParams } from "next/navigation";
import { Suspense, useCallback } from "react";
import { Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { copyDraft, EMPTY, fromEvent } from "@/components/studentNews/draft";
import { NewsForm } from "@/components/studentNews/NewsForm";
import s from "@/components/studentNews/studentNews.module.css";
import { clubApi, getMyClubs, getMyOfficials, getMyStudentNews } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";

/** club과 event가 있으면 동아리 행사의 이름, 때, 장소를 채우고, from이 있으면 끝난 소식의 내용을 채운다 */
function New() {
  const query = useSearchParams(), club = query.get("club"), event = query.get("event"), from = query.get("from");
  const { value, error } = useLoad(useCallback(async () => {
    const [{ managed }, officials, first] = await Promise.all([getMyClubs(), getMyOfficials(), club && event ? clubApi.getEvent(club, event).then((it) => fromEvent(club, it)) : from ? getMyStudentNews(from).then(copyDraft) : EMPTY]);
    // 동아리의 계정은 동아리로 고른다. 멈춘 동아리나 단체의 이름으로는 올릴 수 없다
    const open = officials.filter((it) => it.open), clubs = managed.filter((it) => open.some(({ id }) => id === it.clubId));
    return { clubs, groups: open.filter((it) => it.type === "GROUP"), first: clubs.some((it) => it.clubId === first.clubId) ? first : { ...first, clubId: null } };
  }, [club, event, from]));
  if (error) return <LoadFailed title="소식을 쓸 준비를 하지 못했어요" desc={error} />;
  return value ? <NewsForm first={value.first} clubs={value.clubs} groups={value.groups} /> : <Waiting><div className={s.page} /></Waiting>;
}

export default function NewStudentNewsPage() {
  return <Suspense><New /></Suspense>;
}
