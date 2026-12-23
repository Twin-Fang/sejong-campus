"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { Fragment, use, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { CategoryIcon } from "@/components/CategoryIcon";
import { Icon } from "@/components/Icon";
import { SaveButton } from "@/components/SaveButton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, getNotice, recordView, type NoticeCondition, type NoticeDetail } from "@/lib/api";
import { postedLabel } from "@/lib/campus";
import { interestLabel } from "@/lib/interests";
import { useMaybeMe } from "@/lib/me";
import { eventLabel, fillLabel, leftLabel, periodLabel, RESULT_LABEL, VERDICT_LABEL, verdictLine } from "@/lib/notice";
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
      {c.result ? (fill ? <Link href="/me#profile">{fill}</Link> : <i>{RESULT_LABEL[c.result]}</i>) : null}
    </li>
  );
}

/** 공지 상세. 로그인 없이 열리고, 판정과 저장 여부만 로그인해야 나온다. */
export default function NoticePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  const me = useMaybeMe(), router = useRouter();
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
  if (!found) return <div className={s.page}><BackLink className={`${s.back} hit`} /></div>;
  const n = found, v = verdictLine(n, me !== null), conds = n.eligibility.some((g) => g.conditions.length > 0);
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
          {n.event ? <div><dt>행사</dt><dd>{eventLabel(n.event)}{n.event.timeKnown ? null : <small data-plain="">시간 미정</small>}</dd></div> : null}
          {n.place ? <div><dt>장소</dt><dd>{n.place.text}{n.place.buildings.map((b) => <Fragment key={b.id}><br /><Link href={`/map?building=${encodeURIComponent(b.name)}`}>{b.name} 지도에서 보기</Link></Fragment>)}</dd></div> : null}
        </dl>
        {n.status === "GONE" ? null : (
          <div className={s.act}>
            <a className={`${ui.btn} ${ui.main}`} href={n.url} target="_blank" rel="noopener noreferrer" onClick={() => recordView(n.id)}>원문 보기</a>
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
        <p className={s.foot}>{NOTE}</p>
      </div>
    </div>
  );
}
