import { Button, Modal, Radio, SegmentedControl, Stack, Table } from "@mantine/core";
import { useCallback, useState } from "react";
import { adminClubApi, type ClubApplicant, type ClubEventApplications } from "@/lib/api";
import { applicantAbout, applicantWhen, filterApplicants, isCash, nextWaiting, noReceiptText, PAYMENT_FILTERS, PAYMENT_LABELS, RECEIPT_REASONS, toAnswered, unpaidCount, won, type PaymentFilter } from "@/lib/eventForm";
import { toast } from "@/lib/toast";
import s from "../../members/members.module.css";
import { useLoad } from "../../useLoad";
import { useAct } from "../useAct";
import { Panel, Remind, Waiting } from "./parts";

type Change = (action: () => Promise<unknown>, done?: string) => Promise<boolean>;

/** 신청서 하나. 표시하면 확인을 기다리는 다음 사람으로 넘어간다 */
function Applicant({ clubId, data, person, queue, change, open }: { clubId: string; data: ClubEventApplications; person: ClubApplicant; queue: ClubApplicant[]; change: Change; open: (person: ClubApplicant | null) => void }) {
  const { busy, act, ask, dialog } = useAct(), [asking, setAsking] = useState(false), [reason, setReason] = useState(RECEIPT_REASONS[0]);
  const { payment, state } = person, { eventId, form: { questions } } = data, at = queue.indexOf(person), urlOf = (file: string) => adminClubApi.applicantFileUrl(clubId, eventId, person.id, file);
  const mark = async (status: "PAID" | "AGAIN") => {
    const next = nextWaiting(queue, person.id);
    if (await act(() => change(() => adminClubApi.changePayment(clubId, eventId, person.id, status, status === "AGAIN" ? reason : undefined)), status === "PAID" ? `${person.name} 님을 냈어요로 표시했어요` : `${person.name} 님에게 다시 올려 달라고 알렸어요`)) { setAsking(false); open(next ?? null); }
  };
  const cancel = () => ask({
    title: `${person.name} 님의 신청을 취소할까요?`, desc: payment?.status === "PAID" ? "쓴 답을 지우고 본인에게 알려요. 참가비를 낸 기록과 캡처는 남아요." : "쓴 답과 참가비 기록을 지우고 본인에게 알려요.", label: "신청 취소하기",
    run: () => act(() => change(() => adminClubApi.cancelApplicant(clubId, eventId, person.id)), "신청을 취소했어요").then((ok) => { if (ok) open(null); }),
  });
  return (
    <>
      <div className={s.buttons}><Button variant="default" onClick={() => open(null)}>신청 목록으로</Button><Button variant="default" disabled={at < 1} onClick={() => open(queue[at - 1])}>앞사람</Button><Button variant="default" disabled={at === queue.length - 1} onClick={() => open(queue[at + 1])}>다음 사람</Button></div>
      <Panel title={person.name}>
        <p className={s.meta}>{applicantAbout(person, true)}</p>
        {person.submittedAt ? questions.length ? (
          <ul className={s.list}>
            {toAnswered(questions, person.answers).map(({ question, values }) => (
              <li key={question.id}>
                <strong>{question.content}</strong>
                {question.kind === "PHOTO" && values.length ? <p><a href={urlOf(values[0])} target="_blank" rel="noopener noreferrer">사진 보기</a></p> : <p>{values.join(", ") || "답하지 않았어요"}</p>}
              </li>
            ))}
          </ul>
        ) : <p className={s.empty}>질문 없이 받은 신청이에요</p> : null}
        {person.submittedAt ? <div className={s.buttons}><Button variant="default" disabled={busy} onClick={cancel}>신청 취소하기</Button></div> : null}
      </Panel>
      {payment ? (
        <Panel title={`참가비 ${won(payment.amount)} · ${PAYMENT_LABELS[payment.status]}`}>
          {payment.reason ? <p>{payment.reason}</p> : null}
          {/* 열 때마다 관리 기록에 남으므로 누르기 전에는 캡처를 읽지 않는다 */}
          {payment.receiptId ? <Receipt key={payment.receiptId} src={urlOf(payment.receiptId)} name={person.name} /> : <p>{noReceiptText(person, data)}</p>}
          <div className={s.buttons}>
            {payment.status === "PAID" ? <Button variant="default" disabled={busy} onClick={() => void act(() => change(() => adminClubApi.changePayment(clubId, eventId, person.id, "WAITING")), "확인하기 전으로 돌렸어요")}>표시한 것 되돌리기</Button> : <Button disabled={busy} onClick={() => void mark("PAID")}>냈어요로 표시</Button>}
            {payment.status === "WAITING" && state === "ACTIVE" && !data.canceled ? <Button variant="default" disabled={busy} onClick={() => setAsking(true)}>다시 요청하기</Button> : null}
          </div>
        </Panel>
      ) : null}
      <Modal opened={asking} onClose={() => setAsking(false)} title="왜 다시 올려야 해요?" centered closeButtonProps={{ "aria-label": "닫기" }}>
        <Radio.Group label={`고른 까닭을 ${person.name} 님에게 알려요.`} value={reason} onChange={setReason}><Stack gap="sm" mt="sm">{RECEIPT_REASONS.map((it) => <Radio key={it} value={it} label={it} />)}</Stack></Radio.Group>
        <div className={s.confirm} style={{ marginTop: 16 }}><Button variant="default" onClick={() => setAsking(false)}>닫기</Button><Button loading={busy} onClick={() => void mark("AGAIN")}>다시 요청하기</Button></div>
      </Modal>
      {dialog}
    </>
  );
}

function Receipt({ src, name }: { src: string; name: string }) {
  const [shown, setShown] = useState(false);
  // eslint-disable-next-line @next/next/no-img-element -- 로그인 쿠키로 받는 사진이라 Next 이미지 서버를 거치지 않는다
  return shown ? <a href={src} target="_blank" rel="noopener noreferrer"><img src={src} alt={`${name}의 송금 캡처 (새 창에서 크게 보기)`} style={{ display: "block", maxWidth: "100%", maxHeight: 480 }} /></a> : <Button variant="default" onClick={() => setShown(true)}>송금 캡처 보기</Button>;
}

/** 행사에 신청한 사람과 참가비. 운영진의 화면과 같은 일을 한다 */
export function Applicants({ clubId, eventId, onBack }: { clubId: string; eventId: string; onBack: () => void }) {
  const { data, error, reload } = useLoad(useCallback(() => adminClubApi.getApplicants(clubId, eventId), [clubId, eventId])), { busy, act } = useAct(), [filter, setFilter] = useState<PaymentFilter>("ALL"), [opened, setOpened] = useState<string | null>(null);
  if (!data) return <Waiting error={error} onBack={onBack} />;
  const { applicants, form: { fee, questions } } = data, shown = filterApplicants(applicants, fee ? filter : "ALL"), person = applicants.find((it) => it.id === opened);
  const change: Change = async (action) => { await action(); await reload(); return true; };
  if (person) return <Applicant key={person.id} clubId={clubId} data={data} person={person} queue={shown.includes(person) ? shown : applicants} change={change} open={(next) => setOpened(next?.id ?? null)} />;
  const remind = (send: () => Promise<{ reminded: number }>) => void act(async () => { const { reminded } = await send(); await reload(); toast(`${reminded}명에게 다시 알렸어요`); });
  return (
    <>
      <Button variant="default" onClick={onBack}>행사로</Button>
      <h2 style={{ marginTop: 16 }}>{data.name}</h2>
      <p>{fee ? `모인 금액 ${won(data.collected)} · ${applicants.length}명 가운데 ${filterApplicants(applicants, "PAID").length}명이 냈어요` : `${applicants.length}명이 신청했어요`}</p>
      <p className={s.meta}>캡처와 사진을 열거나 엑셀로 받으면 관리자 기록에 남아요.</p>
      <div className={s.buttons} style={{ marginBottom: 16 }}>
        {applicants.length ? <Button component="a" variant="default" href={adminClubApi.applicantsFileUrl(clubId, eventId)} download>엑셀로 받기</Button> : null}
        {fee && !data.canceled && unpaidCount(applicants) ? <span>내지 않은 사람 <Remind waiting={unpaidCount(applicants)} remindedOn={data.feeRemindedOn} busy={busy} onRemind={() => remind(() => adminClubApi.remindFee(clubId, eventId))} /></span> : null}
        {data.answerOpen && data.unanswered ? <span>답하지 않은 사람 <Remind waiting={data.unanswered} remindedOn={data.remindedOn} busy={busy} onRemind={() => remind(() => adminClubApi.remind(clubId, "events", eventId))} /></span> : null}
      </div>
      {fee ? <SegmentedControl aria-label="참가비 상태" data={PAYMENT_FILTERS.map(({ value, label }) => ({ value, label: `${label} ${filterApplicants(applicants, value).length}` }))} value={filter} onChange={(value) => setFilter(value as PaymentFilter)} /> : null}
      {shown.length ? (
        <div className={s.scroll} style={{ marginTop: 16 }}>
          <Table className={s.table} verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
            <Table.Thead><Table.Tr><Table.Th>이름</Table.Th><Table.Th>학번</Table.Th><Table.Th>동아리</Table.Th><Table.Th>신청</Table.Th>{fee ? <Table.Th>참가비</Table.Th> : null}<Table.Th>답</Table.Th><Table.Th>처리</Table.Th></Table.Tr></Table.Thead>
            <Table.Tbody>{shown.map((it) => <Table.Tr key={it.id}><Table.Td>{it.name}</Table.Td><Table.Td>{it.studentId ?? "-"}</Table.Td><Table.Td>{it.clubName ?? "-"}</Table.Td><Table.Td>{applicantWhen(it)}</Table.Td>{fee ? <Table.Td>{it.payment ? `${PAYMENT_LABELS[it.payment.status]}${isCash(it, data) ? " · 캡처 없음" : ""}` : "-"}</Table.Td> : null}<Table.Td className={s.text}>{toAnswered(questions, it.answers).filter(({ question, values }) => question.kind !== "PHOTO" && values.length).map(({ values }) => values.join(", ")).join(" / ") || "-"}</Table.Td><Table.Td><Button size="compact-md" variant="default" onClick={() => setOpened(it.id)}>신청서 열기</Button></Table.Td></Table.Tr>)}</Table.Tbody>
          </Table>
        </div>
      ) : <p className={s.empty} style={{ marginTop: 16 }}>여기에 해당하는 사람이 없어요</p>}
    </>
  );
}
