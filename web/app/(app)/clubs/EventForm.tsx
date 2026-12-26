import { useRouter } from "next/navigation";
import { useCallback, useState } from "react";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import m from "@/components/market/market.module.css";
import { TextField } from "@/components/TextField";
import { clubApi, type ClubEvent } from "@/lib/api";
import { checkEvent, EVENT_MODES, eventFields, toEventInput, toQuestionInputs, type EventFields } from "@/lib/club";
import { useKept } from "@/lib/kept";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { whenLabel } from "@/lib/when";
import { ClubForm } from "./ClubForm";
import s from "./clubs.module.css";
import { Questions } from "./Questions";

type Fields = { input: EventFields; set: (next: Partial<EventFields>) => void; locked: boolean };
type Step = "EVENT" | "QUESTIONS" | "FEE";

/** 지난 신청서의 질문을 불러온다 */
function PastForms({ clubId, onPick, onClose }: { clubId: string; onPick: (questions: EventFields["questions"]) => void; onClose: () => void }) {
  const { value: forms, error } = useLoad(useCallback(() => clubApi.getPastForms(clubId), [clubId]));
  return (
    <Sheet title="어떤 신청서를 불러올까요?" desc="지금 적은 질문 대신 넣어요. 불러온 뒤 고칠 수 있어요." onClose={onClose}>
      {error ? <p className={s.note} role="alert">지난 신청서를 불러오지 못했어요. {error}</p> : !forms ? <p className={s.note} role="status">불러오고 있어요</p>
        : forms.length ? forms.map((it) => <button key={it.eventId} type="button" onClick={() => onPick(toQuestionInputs(it.questions))}><span>{it.name}<small>{whenLabel(it.startsAt)} · 질문 {it.questions.length}개</small></span></button>)
        : <p className={s.note}>신청서로 받은 행사가 생기면 여기에서 불러올 수 있어요.</p>}
    </Sheet>
  );
}

function QuestionStep({ clubId, input, set, locked }: Fields & { clubId: string }) {
  const [picking, setPicking] = useState(false);
  return (
    <>
      <p className={m.tip}>{locked ? "이미 신청한 사람이 있어서 질문은 바꿀 수 없어요." : "이름, 학번, 학과, 학년은 따로 묻지 않아도 함께 받아요. 질문 없이 참가비만 받을 수도 있어요."}</p>
      {locked ? null : <div className={s.acts}><Button onClick={() => setPicking(true)}>지난 신청서 불러오기</Button></div>}
      <Questions event questions={input.questions} disabled={locked} onChange={(questions) => set({ questions })} />
      {picking ? <PastForms clubId={clubId} onClose={() => setPicking(false)} onPick={(questions) => { set({ questions }); setPicking(false); toast("지난 신청서를 불러왔어요"); }} /> : null}
    </>
  );
}

function FeeStep({ input, set, locked }: Fields) {
  const { paid, amount, bank, accountNumber, accountHolder, feeUntil, receipt } = input, { badAccount, badAmount } = checkEvent(input);
  return (
    <>
      <p className={m.tip}>{locked ? "이미 신청한 사람이 있어서 금액은 바꿀 수 없어요. 계좌와 기한은 바꿀 수 있어요." : "부원이 동아리 계좌로 직접 보내요. 여기에서는 계좌를 알려 주고 냈는지 확인해요."}</p>
      <label className={s.check} style={{ marginTop: 12 }}><input type="checkbox" checked={paid} disabled={locked} onChange={(e) => set({ paid: e.target.checked })} />참가비 받기</label>
      {paid ? (
        <>
          <TextField label="금액 (원)" inputMode="numeric" autoComplete="off" placeholder="35000" maxLength={9} disabled={locked} value={amount} onChange={(e) => set({ amount: e.target.value.replace(/\D/g, "") })} />
          {badAmount ? <p className={m.error} role="alert">참가비는 100만 원까지 적을 수 있어요.</p> : null}
          <TextField label="은행" autoComplete="off" maxLength={20} value={bank} onChange={(e) => set({ bank: e.target.value })} />
          <TextField label="계좌번호" inputMode="numeric" autoComplete="off" maxLength={30} value={accountNumber} onChange={(e) => set({ accountNumber: e.target.value })} />
          {badAccount ? <p className={m.error} role="alert">계좌번호는 숫자와 -로 적어 주세요.</p> : null}
          <TextField label="예금주" autoComplete="off" maxLength={20} value={accountHolder} onChange={(e) => set({ accountHolder: e.target.value })} />
          <TextField label="언제까지 보낼까요?" type="datetime-local" value={feeUntil} onChange={(e) => set({ feeUntil: e.target.value })} />
          <label className={s.check} style={{ marginTop: 12 }}><input type="checkbox" checked={receipt} onChange={(e) => set({ receipt: e.target.checked })} />송금 캡처 받기</label>
          <p className={s.note} style={{ marginTop: 0 }}>신청서에 캡처를 올리는 칸이 생겨요.</p>
        </>
      ) : input.questions.length ? null : <p className={s.note}>질문을 넣거나 참가비를 받으면 행사를 만들 수 있어요.</p>}
    </>
  );
}

function EventStep({ input, set, old, locked }: Fields & { old?: ClubEvent }) {
  const { name, place, startsAt, endsAt, description, mode, answerUntil } = input, { badEnd, badUntil } = checkEvent(input);
  return (
    <>
      <p className={m.tip}>{old ? "시간이나 장소를 바꾸면 부원에게 알려요." : "부원과 운영진에게 보이고 알림이 가요. 만든 뒤에 다른 동아리를 초대할 수 있어요."}</p>
      <TextField label="행사 이름" placeholder="겨울 정기 공연" maxLength={60} value={name} onChange={(e) => set({ name: e.target.value })} />
      <TextField label="시작하는 때" type="datetime-local" value={startsAt} onChange={(e) => set({ startsAt: e.target.value })} />
      <TextField label="끝나는 때 (없어도 돼요)" type="datetime-local" min={startsAt} value={endsAt} onChange={(e) => set({ endsAt: e.target.value })} />
      {badEnd ? <p className={m.error} role="alert">끝나는 때를 시작하는 때보다 늦게 골라 주세요.</p> : null}
      <TextField label="장소 (없어도 돼요)" placeholder="학생회관 소극장" maxLength={100} value={place} onChange={(e) => set({ place: e.target.value })} />
      <label className={m.area}>설명 (없어도 돼요)<textarea rows={5} maxLength={1000} value={description} onChange={(e) => set({ description: e.target.value })} /></label>
      <fieldset className={s.options} disabled={locked} style={{ marginTop: 20 }}>
        <legend>참석을 어떻게 받을까요?</legend>
        {EVENT_MODES.map((it) => <label key={it.value} className={s.option}><input type="radio" name="mode" checked={mode === it.value} onChange={() => set({ mode: it.value })} /><span>{it.label}<small>{it.about}</small></span></label>)}
      </fieldset>
      {locked ? <p className={s.note}>이미 신청한 사람이 있어서 참석을 받는 방법은 바꿀 수 없어요.</p> : null}
      {mode === "NONE" ? null : <TextField label="언제까지 답을 받을까요? (없으면 시작할 때까지)" type="datetime-local" max={startsAt} value={answerUntil} onChange={(e) => set({ answerUntil: e.target.value })} />}
      {badUntil ? <p className={m.error} role="alert">답을 받는 마감은 시작하기 전으로 골라 주세요.</p> : null}
    </>
  );
}

/** 행사 만들기. old를 주면 고친다. 신청서로 받으면 질문과 참가비를 다음 화면에서 차례로 정한다 */
export function EventForm({ clubId, old }: { clubId: string; old?: ClubEvent }) {
  const router = useRouter(), first = eventFields(old), [step, setStep] = useState<Step>("EVENT");
  const [input, setInput] = useKept("event", first), { ready, questionsReady, feeReady } = checkEvent(input), save = old ? "고친 행사 저장하기" : "행사 만들기";
  const fields = { input, set: (next: Partial<EventFields>) => setInput({ ...input, ...next }), locked: !!old?.review?.locked };
  const go = (next: Step) => { setStep(next); scrollTo(0, 0); };
  async function submit() {
    const body = toEventInput(input, old), id = old?.id ?? (await clubApi.createEvent(clubId, body)).id;
    if (old) await clubApi.updateEvent(clubId, id, body);
    toast(old ? "행사를 고쳤어요" : "행사를 만들었어요");
    router.replace(`/clubs/${clubId}/events/${id}`);
  }
  const shared = { dirty: JSON.stringify(input) !== JSON.stringify(first) };
  if (step === "QUESTIONS") return <ClubForm key={step} {...shared} title="무엇을 물어볼까요?" submit="참가비 정하기" ready={questionsReady} onBack={() => go("EVENT")} onSubmit={async () => go("FEE")}><QuestionStep clubId={clubId} {...fields} /></ClubForm>;
  if (step === "FEE") return <ClubForm key={step} {...shared} title="참가비를 받을까요?" submit={save} ready={ready && questionsReady && feeReady} onBack={() => go("QUESTIONS")} onSubmit={submit}><FeeStep {...fields} /></ClubForm>;
  const form = input.mode === "FORM";
  return <ClubForm key={step} {...shared} title={old ? "행사 고치기" : "행사 만들기"} submit={form ? old ? "신청서 고치기" : "신청서 만들기" : save} ready={ready} onSubmit={form ? async () => go("QUESTIONS") : submit}><EventStep {...fields} old={old} /></ClubForm>;
}
