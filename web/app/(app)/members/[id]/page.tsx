"use client";

import { use, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Avatar } from "@/components/Avatar";
import { ProfileReport } from "@/components/ProfileReport";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, getPublicProfile, type PublicProfile } from "@/lib/api";
import { LINK_FIELDS } from "@/lib/introduction";
import { useMe } from "@/lib/me";
import n from "../../notice.module.css";
import s from "./member.module.css";

/** 다른 학생에게 공개한 프로필 */
export default function MemberPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const me = useMe();
  const [profile, setProfile] = useState<PublicProfile | null>(null);
  const [error, setError] = useState<{ missing: boolean; message: string } | null>(null);
  useEffect(() => {
    let alive = true;
    getPublicProfile(id).then(
      (found) => { if (alive) setProfile(found); },
      (err) => {
        // 주소가 회원 번호 모양이 아니면 400이다
        const known = err instanceof ApiError;
        if (alive) setError({ missing: known && (err.status === 404 || err.status === 400), message: known ? err.message : "잠시 뒤 다시 시도해 주세요." });
      });
    return () => { alive = false; };
  }, [id]);

  if (error) return error.missing ? <Missing title="프로필을 찾지 못했어요" /> : <LoadFailed title="프로필을 불러오지 못했어요" desc={error.message} />;
  if (!profile) return (
    <div className={n.page} aria-busy="true">
      <BackLink className={`${n.back} hit`} />
      <Waiting>
        <div className={s.avatar}><Skeleton w="112px" h="112px" radius="16" /></div>
        <h1 className={s.name}><Skeleton w="5em" /></h1>
        <p className={s.school}><Skeleton w="12em" /></p>
        <p className={s.headline}><Skeleton w="60%" /></p>
        <section className={s.sec}><h2><Skeleton w="5em" /></h2><p><Skeleton /><Skeleton w="70%" /></p></section>
      </Waiting>
    </div>
  );
  const { name, admissionYear, major, interests, introduction, avatar } = profile;
  const links = LINK_FIELDS.flatMap(({ key, label }) => { const url = introduction[key]; return url ? [{ label, url }] : []; });
  return (
    <div className={n.page}>
      <BackLink className={`${n.back} hit`} />
      <div className={s.avatar}><Avatar code={avatar} size={112} /></div>
      <h1 className={s.name}>{name}</h1>
      <p className={s.school}>{[admissionYear && `${admissionYear}학번`, major].filter(Boolean).join(" · ")}</p>
      {introduction.headline ? <p className={s.headline}>{introduction.headline}</p> : null}
      {links.length > 0 ? (
        <ul className={s.links}>
          {links.map(({ label, url }) => <li key={label}><a href={url} target="_blank" rel="noopener noreferrer nofollow">{label}</a></li>)}
        </ul>
      ) : null}
      {introduction.about ? <section className={s.sec}><h2>자기소개</h2><p className={s.about}>{introduction.about}</p></section> : null}
      {interests.length > 0 ? <section className={s.sec}><h2>관심 분야</h2><p>{interests.join(" · ")}</p></section> : null}
      {me.id === id ? null : <ProfileReport memberId={id} />}
    </div>
  );
}
