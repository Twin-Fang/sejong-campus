import { useState } from "react";
import { Button } from "@/components/Button";
import { getReportedMessageContext, type ReportedMessage, type ReportedMessageNearby } from "@/lib/api";
import { isImage } from "@/lib/attachments";
import { toastError } from "@/lib/toast";
import c from "../community/community.module.css";
import { formatTime } from "../settings/formatTime";
import { useFail } from "../useLoad";

const SENDERS: Record<ReportedMessageNearby["sender"], string> = { REPORTED: "신고된 학생", OTHER: "다른 참여자", WITHDRAWN: "탈퇴한 학생" };

const Line = ({ message: m, current }: { message: ReportedMessageNearby; current?: boolean }) => (
  <li aria-current={current}><small>{SENDERS[m.sender]} · {formatTime(m.createdAt)}</small>{[m.content, m.photoCount ? `사진 ${m.photoCount}장` : "", m.documentCount ? `파일 ${m.documentCount}개` : ""].filter(Boolean).join("\n")}</li>
);

/** 신고된 메시지의 앞뒤 대화. 사적인 내용이고 본 것이 기록에 남으므로, 상세를 열어도 버튼을 눌러야 받아 온다 */
export function NearbyMessages({ report }: { report: ReportedMessage }) {
  const [nearby, setNearby] = useState<Awaited<ReturnType<typeof getReportedMessageContext>> | null>(null), [busy, setBusy] = useState(false);
  const fail = useFail();
  async function open() {
    setBusy(true);
    try {
      setNearby(await getReportedMessageContext(report.id));
    } catch (err) {
      const message = fail(err);
      if (message) toastError(message);
    }
    setBusy(false);
  }
  if (!nearby) return <div className={c.nearby}><Button disabled={busy} onClick={() => void open()}>앞뒤 대화 보기</Button><p className={c.meta}>누르면 관리 기록에 남아요</p></div>;
  return (
    <div className={c.nearby}>
      <ol aria-label="앞뒤 대화">
        {nearby.before.map((m, i) => <Line key={i} message={m} />)}
        <Line current message={{ sender: report.author ? "REPORTED" : "WITHDRAWN", content: report.content, photoCount: report.files.filter(isImage).length, documentCount: report.files.filter((f) => !isImage(f)).length, createdAt: report.createdAt }} />
        {nearby.after.map((m, i) => <Line key={i} message={m} />)}
      </ol>
    </div>
  );
}
