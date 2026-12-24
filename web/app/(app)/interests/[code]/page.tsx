"use client";

import Link from "next/link";
import { use, useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { CategoryIcon } from "@/components/CategoryIcon";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { Skeleton, THREE } from "@/components/Skeleton";
import { addInterest, ApiError, getActivity, type KnowledgeGroup } from "@/lib/api";
import { interestIcon, interestLabel } from "@/lib/interests";
import { useMe, useSetMe } from "@/lib/me";
import { agoLabel, leftLabel } from "@/lib/notice";
import { localDate } from "@/lib/saves";
import { toast, toastError } from "@/lib/toast";
import s from "../../notice.module.css";

/** 분야 모아 보기: 홈의 내 지식 그래프에서 분야를 누르면 열린다. 그 분야에서 저장하거나 열어 본 공지를 모은다. */
export default function InterestPage({ params }: { params: Promise<{ code: string }> }) {
  const { code } = use(params);
  const me = useMe(), setMe = useSetMe();
  const [group, setGroup] = useState<KnowledgeGroup | null>(null);
  // 분류에 없는 코드는 모아 볼 것이 없으므로 부르지 않고 안내만 한다
  const known = interestIcon(code) !== undefined;
  const [error, setError] = useState("");
  const [now] = useState(() => new Date());
  const chosen = me.interests.some((i) => i.code === code);
  useEffect(() => {
    if (!known) return;
    // 내 활동 응답에서 이 분야를 고른다. 홈 응답은 실패를 빈 값으로 바꿔서 쓰지 않는다
    getActivity().then(
      (activity) => setGroup(activity.byCategory.find((g) => g.code === code) ?? { code, label: interestLabel(code), chosen: false, notices: [] }),
      (err) => setError(err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요."),
    );
  }, [code, known]);

  async function add() {
    try { setMe(await addInterest(code)); toast("관심 분야에 넣었어요"); }
    catch (err) { toastError(err instanceof ApiError ? err.message : "지금은 넣지 못했어요. 잠시 뒤 다시 시도해 주세요."); }
  }
  if (!known) return <Missing title="분야를 찾지 못했어요" />;
  if (error) return <LoadFailed title="공지를 불러오지 못했어요" desc={error} />;
  const today = localDate(now);
  return (
    <div className={`${s.page} ${s.cat}`}>
      <BackLink className={`${s.back} hit`} />
      {group ? (
        <>
          <div className={s.cathead} data-on={chosen ? "" : undefined}>
            <CategoryIcon code={code} />
            <h1>{group.label}</h1>
            <p>
              {chosen ? "내가 고른 관심 분야예요. " : group.notices.length > 0 ? "고르지 않았지만 자주 열어 본 분야예요. " : ""}
              {group.notices.length > 0 ? `저장하거나 열어 본 공지 ${group.notices.length}건을 모았어요.` : "아직 저장하거나 열어 본 공지가 없어요."}
            </p>
            {chosen ? null : <button type="button" className={s.add} onClick={add}>관심 분야에 넣기</button>}
          </div>
          <ul className={s.catlist}>
            {group.notices.map((n) => (
              <li key={n.id}>
                <Link href={`/notices/${n.id}`}>
                  <i data-k={n.kind} />
                  <span>{n.title}<small>{agoLabel(n.at, n.kind, now)}</small></span>
                  <em data-plain={n.applyEnd ? undefined : ""}>{leftLabel(n.applyEnd, today, n.status)}</em>
                </Link>
              </li>
            ))}
          </ul>
        </>
      ) : (
        // 분야 이름과 아이콘은 주소의 코드로 이미 안다
        <>
          <div className={s.cathead} data-on={chosen ? "" : undefined}>
            <CategoryIcon code={code} />
            <h1>{interestLabel(code)}</h1>
            <p><Skeleton w="12em" /> <Skeleton w="12em" /></p>
            {chosen ? null : <Skeleton w="140px" h="46px" style={{ marginTop: 20 }} />}
          </div>
          <ul className={s.catlist} inert>
            {THREE.map((i) => (
              <li key={i}>
                <a>
                  <Skeleton w="10px" h="10px" radius="full" style={{ marginTop: 9 }} />
                  <span><Skeleton w="70%" /><small><Skeleton w="40%" /></small></span>
                  <em><Skeleton w="5em" /></em>
                </a>
              </li>
            ))}
          </ul>
        </>
      )}
    </div>
  );
}
