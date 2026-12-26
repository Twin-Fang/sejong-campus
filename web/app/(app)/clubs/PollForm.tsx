import { useRouter } from "next/navigation";
import m from "@/components/market/market.module.css";
import { TextField } from "@/components/TextField";
import { clubApi, type ClubPoll } from "@/lib/api";
import { fromInput } from "@/lib/club";
import { useKept } from "@/lib/kept";
import { toast } from "@/lib/toast";
import { seoulTime } from "@/lib/when";
import { ClubForm } from "./ClubForm";
import s from "./clubs.module.css";
import { areOptionsReady, Options } from "./Options";

/** 투표 만들기. old를 주면 고치고, 누가 고른 뒤에는 마감만 바꾼다 */
export function PollForm({ clubId, old }: { clubId: string; old?: ClubPoll }) {
  const router = useRouter(), started = !!old?.answered, first = { question: old?.question ?? "", options: old?.options.map((it) => it.content) ?? ["", ""], multiple: old?.multiple ?? false, anonymous: old?.anonymous ?? false, closesAt: old?.closesAt ? seoulTime(old.closesAt) : "" };
  const [input, setInput] = useKept("poll", first), { question, options, multiple, anonymous, closesAt } = input;
  const set = (next: Partial<typeof first>) => setInput({ ...input, ...next });
  async function save() {
    const body = { question: question.trim(), options: options.map((it) => it.trim()), multiple, anonymous, closesAt: fromInput(closesAt, old?.closesAt) }, id = old?.id ?? (await clubApi.createPoll(clubId, body)).id;
    if (old) await clubApi.updatePoll(clubId, id, body);
    toast(old ? "투표를 고쳤어요" : "투표를 시작했어요");
    router.replace(`/clubs/${clubId}/polls/${id}`);
  }
  return (
    <ClubForm title={old ? "투표 고치기" : "투표 만들기"} submit={old ? "고친 투표 저장하기" : "투표 시작하기"} dirty={JSON.stringify(input) !== JSON.stringify(first)} ready={!!question.trim() && areOptionsReady(options)} onSubmit={save}>
      <p className={m.tip}>{started ? "이미 고른 사람이 있어서 마감 시간만 바꿀 수 있어요." : "부원과 운영진에게만 보이고 알림이 가요."}</p>
      <TextField label="질문" placeholder="회식은 언제가 좋아요?" maxLength={100} disabled={started} value={question} onChange={(e) => set({ question: e.target.value })} />
      <Options options={options} disabled={started} onChange={(next) => set({ options: next })} />
      <label className={s.check} style={{ marginTop: 12 }}><input type="checkbox" disabled={started} checked={multiple} onChange={(e) => set({ multiple: e.target.checked })} />여러 개 고를 수 있어요</label>
      <label className={s.check} style={{ marginTop: 0 }}><input type="checkbox" disabled={started} checked={anonymous} onChange={(e) => set({ anonymous: e.target.checked })} />익명으로 받을게요</label>
      {anonymous ? <p className={s.note} style={{ marginTop: 0 }}>누가 골랐는지는 운영진도 볼 수 없어요.</p> : null}
      <TextField label="마감하는 때 (없어도 돼요)" type="datetime-local" value={closesAt} onChange={(e) => set({ closesAt: e.target.value })} />
    </ClubForm>
  );
}
