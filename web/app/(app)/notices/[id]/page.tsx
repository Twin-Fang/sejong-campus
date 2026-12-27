"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { Fragment, use, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { CategoryIcon } from "@/components/CategoryIcon";
import { Icon } from "@/components/Icon";
import { NextNotices } from "@/components/NextNotices";
import { SaveButton } from "@/components/SaveButton";
import { Skeleton, THREE } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { contestHref } from "@/lib/gather";
import ui from "@/components/ui.module.css";
import { ApiError, getNotice, recordView, type NoticeCondition, type NoticeDetail } from "@/lib/api";
import { postedLabel } from "@/lib/campus";
import { useClassNote } from "@/lib/classes";
import { interestLabel } from "@/lib/interests";
import { useMaybeMe } from "@/lib/me";
import { eventLabel, fillLabel, leftLabel, pastDateLabel, periodLabel, RESULT_LABEL, VERDICT_LABEL, verdictLine } from "@/lib/notice";
import { localDate } from "@/lib/saves";
import s from "../../notice.module.css";

const RESULT_ICON = { MATCH: "check", MISMATCH: "no", UNKNOWN: "unknown" } as const;
const NOTE = "이 화면은 원문에서 뽑은 내용이에요. 지원하기 전에 원문을 꼭 확인해 주세요.";

// 조건 한 줄: 결과 기호, 조건 이름, 근거 문장, 무엇과 견줬는지. 로그인 전에는 조건과 근거만 보인다
function Condition({ c }: { c: NoticeCondition }) {
  const fill = fillLabel(c);
  return (
    <li data-r={c.result ?? "none"}>
      {c.result ? <Icon name={RESULT_ICON[c.result]} /> : null}
      <div><b>{c.text}</b><q>{c.evidence}</q>{c.basis ? <u>{c.basis}</u> : null}</div>
      {c.result ? (fill ? <Link href={c.field === "GPA" ? "/me#gpa" : "/me#language"}>{fill}</Link> : <i>{RESULT_LABEL[c.result]}</i>) : null}
    </li>
  );
}

// 받기 전의 모습: 실제 화면의 뼈대에 덩어리만 채운다. "뒤로"는 바로 누를 수 있다
function NoticeSkeleton() {
  return (
    <div className={s.page} data-two="">
      <div className={s.topblock}>
        <BackLink className={`${s.back} hit`} />
        <div inert>
          <p className={s.meta}><Skeleton w="30px" h="30px" /><span><b><Skeleton w="4em" /></b><Skeleton w="12em" /></span></p>
          {/* 폭을 글자처럼 잡아 좁은 화면에서만 두 줄이 된다 */}
          <div className={s.head}><h1><Skeleton w="320px" /> <Skeleton w="180px" /></h1></div>
        </div>
      </div>
      <aside className={s.side} inert>
        <p className={s.verdict}><Skeleton w="28px" h="28px" /><span style={{ flex: 1 }}><strong><Skeleton w="8em" /></strong><Skeleton w="12em" /></span></p>
        <dl className={s.dl}>
          {[0, 1].map((i) => <div key={i}><dt><Skeleton w="2em" /></dt><dd><Skeleton w="80%" /></dd></div>)}
        </dl>
        <div className={s.act}><Skeleton h="56px" radius="16" /><p><Skeleton w="90%" /><Skeleton w="40%" /></p></div>
      </aside>
      <div className={s.body} inert>
        <section className={s.sec}>
          <h2><Skeleton w="4em" /></h2>
          <ul className={s.conds}>
            {THREE.map((i) => <li key={i}><Skeleton w="22px" h="22px" radius="full" /><div><b><Skeleton w="60%" /></b><q style={{ quotes: "none" }}><Skeleton w="90%" /></q></div></li>)}
          </ul>
        </section>
      </div>
    </div>
  );
}

/** 공지 상세. 로그인 없이 열리고, 판정과 저장 여부만 로그인해야 나온다. */
export default function NoticePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const me = useMaybeMe(), router = useRouter(), classNote = useClassNote();
  const [found, setFound] = useState<NoticeDetail | null>(null);
  const [error, setError] = useState<{ gone: boolean; message: string } | null>(null);
  const [today] = useState(() => localDate());
  useEffect(() => {
    getNotice(id).then(setFound, (err) => setError(err instanceof ApiError
      // 400은 주소의 공지 번호 모양이 틀린 것이라 없는 공지와 같다
      ? { gone: err.status === 404 || err.status === 400, message: err.message }
      : { gone: false, message: "잠시 뒤 다시 시도해 주세요." }));
  }, [id, me]);

  if (!found && error) return error.gone ? <Missing title="공지를 찾지 못했어요" /> : <LoadFailed title="공지를 불러오지 못했어요" desc={error.message} />;
  if (!found) return <NoticeSkeleton />;
  const n = found, v = verdictLine(n, me !== null), conds = n.eligibility.some((g) => g.conditions.length > 0);
  const eventNote = n.event ? classNote(n.event) : null;
  const line = <><Icon name={v.icon} /><span><strong>{v.title}</strong>{v.note ? <span>{v.note}</span> : null}</span></>;
  return (
    <div className={s.page} data-two="">
      <div className={s.topblock}>
        <BackLink className={`${s.back} hit`} />
        <p className={s.meta}><CategoryIcon code={n.category} /><span><b>{interestLabel(n.category)}</b>{n.organization} · {postedLabel(n.postedAt)}</span></p>
        <div className={s.head}><h1>{n.title}</h1><SaveButton key={String(n.saved)} documentId={n.id} initial={n.saved} /></div>
      </div>
      <aside className={s.side}>
        {v.icon === "person"
          ? <button type="button" className={s.verdict} onClick={() => router.push("/login")}>{line}</button>
          : <p className={s.verdict} data-tone={v.tone}>{line}</p>}
        <dl className={s.dl}>
          {n.applyStart || n.applyEnd ? <div><dt>신청</dt><dd>{periodLabel(n.applyStart, n.applyEnd, n.applyEndTime)}{n.applyState === "OPEN" && n.applyEnd ? <small>{leftLabel(n.applyEnd, today)}</small> : null}</dd></div> : null}
          {n.event ? <div><dt>행사</dt><dd>{eventLabel(n.event)}{n.event.timeKnown ? null : <small data-plain="">시간 미정</small>}{eventNote ? <small data-plain="">{eventNote}</small> : null}</dd></div> : null}
          {n.place ? <div><dt>장소</dt><dd>{n.place.text}{n.place.buildings.map((b) => <Fragment key={b.id}><br /><Link href={`/map?building=${encodeURIComponent(b.name)}`}>{b.name} 지도에서 보기</Link></Fragment>)}</dd></div> : null}
        </dl>
        {n.status === "GONE" ? null : (
          <div className={s.act}>
            <a className={`${ui.btn} ${ui.main}`} href={n.url} target="_blank" rel="noopener noreferrer" onClick={() => recordView(n.id)}>원문 보기</a>
            {n.category === "CONTEST" && n.applyState !== "CLOSED" ? <Link className={ui.btn} href={contestHref(n.title, n.applyEnd)}>같이 나갈 사람 찾기</Link> : null}
            <p>{NOTE}</p>
          </div>
        )}
      </aside>
      <div className={s.body}>
        {conds ? (
          <section className={s.sec}>
            <h2>지원 조건</h2>
            {n.eligibility.map((g) => (
              <div key={g.program ?? ""}>
                {g.program ? <h3>{g.program}{g.verdict ? <em>{VERDICT_LABEL[g.verdict]}</em> : null}</h3> : null}
                <ul className={s.conds}>{g.conditions.map((c) => <Condition key={c.text} c={c} />)}</ul>
              </div>
            ))}
          </section>
        ) : null}
        {n.submissions.length > 0 ? <section className={s.sec}><h2>제출 서류</h2><p className={s.plain}>{n.submissions.join(", ")}</p></section> : null}
        {n.pastPosts.length > 0 ? (
          <section className={s.sec}>
            <h2>지난번에는 이때 올라왔어요</h2>
            <ul className={s.past}>
              {n.pastPosts.map((p) => <li key={p.id}><Link href={`/notices/${p.id}`}><b>{pastDateLabel(p.publishedAt)}</b><span>{p.title}</span></Link></li>)}
            </ul>
          </section>
        ) : null}
        {n.status === "GONE" ? null : <p className={s.foot}>{NOTE}</p>}
      </div>
      <div className={s.next}><NextNotices notice={n} today={today} /></div>
    </div>
  );
}
