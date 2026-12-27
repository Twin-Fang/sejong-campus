import { Badge, Button, Modal, Textarea } from "@mantine/core";
import { useState } from "react";
import type { AdminStudentNews, StudentNewsAction } from "@/lib/api";
import m from "../members/members.module.css";
import s from "./studentNews.module.css";

export const HOME = "/admin/student-news";

/** 확인할 고친 내용이 있는지 */
export const isEdited = ({ detail: { status, edit }, deletedAt }: AdminStudentNews) => !deletedAt && status === "APPROVED" && edit !== null && edit.reason === null;
/** 관리자가 볼 내용. 고친 신청이면 고친 것이다 */
export const contentOf = (it: AdminStudentNews) => (isEdited(it) ? it.detail.edit!.content : it.detail.news);

/** 멈추거나 지운 동아리나 단체의 소식이면 상태와 함께 알린다 */
export const StateBadge = ({ it }: { it: AdminStudentNews }) => <><State it={it} />{it.hostOpen ? null : <> <Badge color="gray" miw="max-content">멈추거나 지운 계정</Badge></>}</>;

function State({ it }: { it: AdminStudentNews }) {
  const { status, news } = it.detail;
  if (it.deletedAt) return <Badge color="gray" miw="max-content">지웠어요</Badge>;
  if (isEdited(it)) return <Badge color="orange" miw="max-content">고친 신청</Badge>;
  if (status === "PENDING") return <Badge color="orange" miw="max-content">새 신청</Badge>;
  if (status === "REJECTED") return <Badge color="gray" miw="max-content">돌려보냈어요</Badge>;
  if (status === "HIDDEN") return <Badge color="gray" miw="max-content">내렸어요</Badge>;
  return news.ended ? <Badge color="gray" miw="max-content">끝났어요</Badge> : <Badge color="green" miw="max-content">올라가 있어요</Badge>;
}

export type ReasonedAction = Extract<StudentNewsAction, "REJECT" | "TAKE_DOWN" | "DELETE" | "PURGE">;
const ASKS: Record<ReasonedAction, { title: string; desc: string; label: string; presets: string[] }> = {
  REJECT: { title: "돌려보낼까요?", desc: "적은 까닭이 신청한 학생에게 보여요.", label: "돌려보내기", presets: ["포스터 글씨가 잘 보이지 않아요.", "어디서 만나는지 방 번호까지 적어 주세요.", "학교 안에서 하는 행사만 올릴 수 있어요.", "물건이나 가게를 파는 광고는 올릴 수 없어요."] },
  TAKE_DOWN: { title: "소식을 내릴까요?", desc: "목록에서 바로 빠지고, 까닭이 올린 학생에게 보여요.", label: "내리기", presets: ["행사가 취소됐어요.", "내용이 사실과 달라요.", "다른 사람의 사진이나 그림이에요."] },
  DELETE: { title: "소식을 지울까요?", desc: "90일 동안 보관하고, 그동안 되돌릴 수 있어요.", label: "지우기", presets: ["광고를 되풀이해서 올렸어요.", "같은 소식을 두 번 올렸어요."] },
  PURGE: { title: "바로 완전히 지울까요?", desc: "포스터와 내용을 되돌릴 수 없어요. 누가 왜 지웠는지는 관리 기록에 남아요.", label: "완전히 지우기", presets: ["개인정보가 들어 있어요.", "올린 학생이 지워 달라고 했어요."] },
};

/** 까닭을 적어야 할 수 있는 일. 자주 쓰는 까닭은 눌러서 채운다 */
export function ReasonModal({ action, busy, onClose, onDo }: { action: ReasonedAction; busy: boolean; onClose: () => void; onDo: (reason: string) => void }) {
  const [reason, setReason] = useState(""), { title, desc, label, presets } = ASKS[action];
  return (
    <Modal opened onClose={onClose} title={title} centered closeButtonProps={{ "aria-label": "닫기" }}>
      <p>{desc}</p>
      <div className={s.presets}>{presets.map((it) => <Button key={it} variant="default" size="compact-sm" onClick={() => setReason(it)}>{it}</Button>)}</div>
      <Textarea label="까닭" data-autofocus maxLength={200} autosize minRows={3} value={reason} onChange={(e) => setReason(e.currentTarget.value)} />
      <div className={m.confirm} style={{ marginTop: 16 }}><Button variant="default" onClick={onClose}>닫기</Button><Button loading={busy} disabled={!reason.trim()} onClick={() => onDo(reason.trim())}>{label}</Button></div>
    </Modal>
  );
}
