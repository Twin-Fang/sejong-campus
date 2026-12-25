"use client";

import Link from "next/link";
import { use, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Skeleton, THREE } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, getProfessor, type Professor } from "@/lib/api";
import n from "../../../notice.module.css";
import a from "../../../account.module.css";
import g from "../../graduate.module.css";
import s from "../labs.module.css";

/** 밖에서 모은 주소라 http와 https만 링크로 건다. */
const webUrl = (url: string | null) => (url && /^https?:\/\//i.test(url) ? url : null);

function OutLink({ href, children }: { href: string; children: string }) {
  return <a href={href} target="_blank" rel="noopener noreferrer">{children}</a>;
}

/** 연구실 상세. 학과 페이지에 없는 값은 줄을 빼고 아래에 한 번에 알린다. */
export default function LabPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const [found, setFound] = useState<Professor | null>(null);
  const [error, setError] = useState<{ gone: boolean; message: string } | null>(null);
  useEffect(() => {
    getProfessor(id).then(setFound, (err) => setError(err instanceof ApiError ? { gone: err.status === 404, message: err.message } : { gone: false, message: "잠시 뒤 다시 시도해 주세요." }));
  }, [id]);
  // 목록을 조금만 내렸다가 오면 그만큼 내려간 채로 남아 "뒤로"가 머리줄에 가린다
  useEffect(() => { scrollTo({ top: 0, behavior: "instant" }); }, []);

  if (error) return error.gone ? <Missing title="연구실을 찾지 못했어요" /> : <LoadFailed title="연구실을 불러오지 못했어요" desc={error.message} />;
  if (!found) {
    return (
      <div className={n.page}>
        <BackLink className={`${n.back} hit`} />
        <div inert>
          <div className={n.head}><h1><Skeleton w="6em" /></h1></div>
          <dl className={n.dl}>{THREE.map((i) => <div key={i}><dt><Skeleton w="4em" /></dt><dd><Skeleton w="70%" /></dd></div>)}</dl>
        </div>
      </div>
    );
  }
  const homepage = webUrl(found.homepageUrl), source = webUrl(found.sourceUrl), phdkim = webUrl(found.phdkimUrl);
  const missing = [!found.researchField && "연구분야", !found.office && "연구실 위치", !homepage && "홈페이지"].filter(Boolean);
  return (
    <div className={n.page}>
      <BackLink className={`${n.back} hit`} />
      <div className={n.head}><h1>{found.name} {found.position}</h1></div>
      <dl className={`${n.dl} ${s.value}`}>
        <div><dt>소속</dt><dd>{found.departments.join(", ")}</dd></div>
        {found.major ? <div><dt>세부 전공</dt><dd>{found.major}</dd></div> : null}
        {found.researchField ? <div><dt>연구분야</dt><dd>{found.researchField}</dd></div> : null}
        {found.office ? <div><dt>연구실 위치</dt><dd>{found.office}</dd></div> : null}
        {homepage ? <div><dt>홈페이지</dt><dd><OutLink href={homepage}>홈페이지 열기</OutLink></dd></div> : null}
        {phdkim ? <div><dt>김박사넷</dt><dd><OutLink href={phdkim}>김박사넷에서 보기</OutLink></dd></div> : null}
        {source ? <div><dt>출처</dt><dd><OutLink href={source}>학과 교수진 페이지 보기</OutLink></dd></div> : null}
      </dl>
      {missing.length > 0 ? <p className={a.none}>{missing.join(", ")}는 학과 페이지에서 찾지 못했어요.</p> : null}
      <p className={g.labs}><Link href={`/graduate/recruits?lab=${id}`}>이 연구실의 모집 글 보기</Link><Link href={`/graduate/recruits/write?lab=${id}`}>모집 글 쓰기</Link></p>
    </div>
  );
}
