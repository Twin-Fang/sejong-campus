import Link from "next/link";
import { useCallback } from "react";
import { getSimilarNotices, type NoticeDetail } from "@/lib/api";
import { setDraftQuestion } from "@/lib/ask";
import { daysLeft, leftLabel } from "@/lib/notice";
import { useLoad } from "@/lib/useLoad";
import h from "./community/home/home.module.css";
import { Icon } from "./Icon";
import { Related } from "./Related";
import s from "./Related.module.css";

const SOON_DAYS = 3;

/** 공지 끝에서 질문과 비슷한 공지로 이어 준다. */
export function NextNotices({ notice: { id, title }, today }: { notice: Pick<NoticeDetail, "id" | "title">; today: string }) {
  const { value } = useLoad(useCallback(() => getSimilarNotices(id), [id]));
  return (
    <>
      <Related><Link href="/search" className={s.link} onClick={() => setDraftQuestion(`'${title}' 공지에 대해 알려 줘`)}><Icon name="search" /><span>이 공지로 질문하기</span><Icon name="next" size={18} /></Link></Related>
      {value?.length ? (
        <Related title="비슷한 공지" columns>
          <ul className={h.rows}>
            {value.map((n) => (
              <li key={n.id}>
                <Link href={`/notices/${n.id}`}>
                  <span><strong>{n.title}</strong><small>{n.organization}</small></span>
                  {n.applyEnd ? <em className={`${s.left} ${daysLeft(n.applyEnd, today) <= SOON_DAYS ? s.hot : ""}`}>{leftLabel(n.applyEnd, today)}</em> : null}
                </Link>
              </li>
            ))}
          </ul>
        </Related>
      ) : null}
    </>
  );
}
