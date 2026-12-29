"use client";

import { Badge, Button, Modal, Paper, Table, TextInput } from "@mantine/core";
import { useState } from "react";
import { adminQuizImageUrl, type AdminQuizDetail, type AdminQuizRoom, type QuizPhase, type QuizQuestion } from "@/lib/api";
import { kindName, sayAnswers } from "@/lib/quiz";
import { fullTime } from "../members/format";
import s from "../members/members.module.css";
import { REASONS } from "../reports/ReportDetail";

export const studentOf = ({ studentId, studentName }: { studentId: string | null; studentName: string | null }) => (studentId ? `${studentId} ${studentName}` : "탈퇴한 학생");
export const isOver = (phase: QuizPhase) => phase === "CLOSED" || phase === "FINISHED";
export const RoomState = ({ phase }: { phase: QuizPhase }) => <Badge color={isOver(phase) ? "gray" : "green"}>{phase === "CLOSED" ? "닫혔어요" : phase === "FINISHED" ? "다 풀었어요" : "열려 있어요"}</Badge>;
export const ReportCount = ({ openReportCount, reportCount }: Pick<AdminQuizRoom, "openReportCount" | "reportCount">) => (openReportCount ? <Badge color="orange">처리 전 {openReportCount}건</Badge> : reportCount ? `${reportCount}건 처리했어요` : "–");

export function Reports({ reports, busy, onDismiss }: { reports: AdminQuizDetail["reports"]; busy: boolean; onDismiss: () => void }) {
  return (
    <Paper withBorder component="section" className={s.panel}>
      <h2>받은 신고 {reports.length}건</h2>
      {reports.length ? <ul className={s.list}>{reports.map((it, i) => <li key={i}><strong>{REASONS[it.reason]}</strong> {it.handledAt ? null : <Badge color="orange">처리 전</Badge>}{it.detail ? <p>{it.detail}</p> : null}<p className={s.meta}>신고한 학생 {it.studentId} {it.studentName} · {fullTime(it.createdAt)}{it.handledAt ? ` · ${it.handledBy} 님이 ${fullTime(it.handledAt)}에 처리했어요` : ""}</p></li>)}</ul> : <p className={s.empty}>받은 신고가 없어요</p>}
      {reports.some((it) => !it.handledAt) ? <Button variant="default" disabled={busy} onClick={onDismiss}>문제없음</Button> : null}
    </Paper>
  );
}

export function Questions({ place, id, questions }: { place: "quiz" | "room"; id: string; questions: QuizQuestion[] }) {
  return (
    <Paper withBorder component="section" className={s.panel}>
      <h2>문제와 정답</h2>
      {questions.length ? (
        <div className={s.scroll}>
          <Table className={s.table} style={{ minWidth: 960 }} verticalSpacing="sm">
            <Table.Thead><Table.Tr>{["번호", "종류", "문제", "사진", "정답", "해설"].map((it) => <Table.Th key={it}>{it}</Table.Th>)}</Table.Tr></Table.Thead>
            <Table.Tbody>
              {questions.map((it, i) => (
                <Table.Tr key={i}>
                  <Table.Td>{i + 1}</Table.Td><Table.Td>{kindName(it.kind)}</Table.Td>
                  <Table.Td className={s.text}>{it.text || "–"}{it.kind === "CHOICE" ? <p className={s.meta}>{it.choices.map((choice, at) => `${at + 1}. ${choice}`).join(" · ")}</p> : null}</Table.Td>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <Table.Td>{it.imageId ? <a href={adminQuizImageUrl(place, id, i + 1)} target="_blank" rel="noopener noreferrer"><img src={adminQuizImageUrl(place, id, i + 1)} alt={`${i + 1}번 문제의 사진`} style={{ display: "block", maxWidth: 160, maxHeight: 100 }} /></a> : "–"}</Table.Td>
                  <Table.Td className={s.text}>{it.answers.length ? sayAnswers(it) : "–"}</Table.Td><Table.Td className={s.text}>{it.explanation || "–"}</Table.Td>
                </Table.Tr>
              ))}
            </Table.Tbody>
          </Table>
        </div>
      ) : <p className={s.empty}>아직 문제가 없어요</p>}
    </Paper>
  );
}

/** 까닭을 적고 숨기거나 닫는다 */
export function ReasonModal({ title, desc, placeholder, to, label, busy, onSubmit, onClose }: { title: string; desc: string; placeholder: string; /** 까닭을 보는 사람 */ to: string; label: string; busy: boolean; onSubmit: (reason: string) => void; onClose: () => void }) {
  const [reason, setReason] = useState("");
  return (
    <Modal opened onClose={onClose} title={title} centered closeButtonProps={{ "aria-label": "닫기" }}>
      <form className={s.form} onSubmit={(e) => { e.preventDefault(); onSubmit(reason.trim()); }}>
        <div>{desc}</div>
        <TextInput label="까닭" required maxLength={100} placeholder={placeholder} description={`${to}에게 보여요`} inputWrapperOrder={["label", "input", "description", "error"]} value={reason} onChange={(e) => setReason(e.currentTarget.value)} />
        <div className={s.confirm}><Button variant="default" onClick={onClose}>닫기</Button><Button type="submit" loading={busy} disabled={!reason.trim()}>{label}</Button></div>
      </form>
    </Modal>
  );
}
