import { useRouter } from "next/navigation";
import m from "@/components/market/market.module.css";
import { TextField } from "@/components/TextField";
import { clubApi, type ClubEvent } from "@/lib/api";
import { fromInput } from "@/lib/club";
import { useKept } from "@/lib/kept";
import { toast } from "@/lib/toast";
import { seoulTime } from "@/lib/when";
import { ClubForm } from "./ClubForm";
import s from "./clubs.module.css";

const inputOf = (iso?: string | null) => (iso ? seoulTime(iso) : "");

/** 행사 만들기. old를 주면 고친다 */
export function EventForm({ clubId, old }: { clubId: string; old?: ClubEvent }) {
  const router = useRouter(), first = { name: old?.name ?? "", place: old?.place ?? "", startsAt: inputOf(old?.startsAt), endsAt: inputOf(old?.endsAt), description: old?.description ?? "", answerable: old?.answerable ?? true, answerUntil: inputOf(old?.answerUntil) };
  const [input, setInput] = useKept("event", first), { name, place, startsAt, endsAt, description, answerable, answerUntil } = input;
  const set = (next: Partial<typeof first>) => setInput({ ...input, ...next });
  const badEnd = !!startsAt && !!endsAt && endsAt <= startsAt, badUntil = answerable && !!startsAt && !!answerUntil && answerUntil > startsAt;
  async function save() {
    const body = {
      name: name.trim(), place: place.trim() || null, startsAt: fromInput(startsAt, old?.startsAt)!, endsAt: fromInput(endsAt, old?.endsAt), description: description.trim() || null,
      answerable, answerUntil: answerable ? fromInput(answerUntil, old?.answerUntil) : null,
    }, id = old?.id ?? (await clubApi.createEvent(clubId, body)).id;
    if (old) await clubApi.updateEvent(clubId, id, body);
    toast(old ? "행사를 고쳤어요" : "행사를 만들었어요");
    router.replace(`/clubs/${clubId}/events/${id}`);
  }
  return (
    <ClubForm title={old ? "행사 고치기" : "행사 만들기"} submit={old ? "고친 행사 저장하기" : "행사 만들기"} dirty={JSON.stringify(input) !== JSON.stringify(first)} ready={!!name.trim() && !!startsAt && !badEnd && !badUntil} onSubmit={save}>
      <p className={m.tip}>{old ? "시간이나 장소를 바꾸면 부원에게 알려요." : "부원과 운영진에게만 보이고 알림이 가요. 만든 뒤에 다른 동아리를 초대할 수 있어요."}</p>
      <TextField label="행사 이름" placeholder="겨울 정기 공연" maxLength={60} value={name} onChange={(e) => set({ name: e.target.value })} />
      <TextField label="시작하는 때" type="datetime-local" value={startsAt} onChange={(e) => set({ startsAt: e.target.value })} />
      <TextField label="끝나는 때 (없어도 돼요)" type="datetime-local" min={startsAt} value={endsAt} onChange={(e) => set({ endsAt: e.target.value })} />
      {badEnd ? <p className={m.error} role="alert">끝나는 때를 시작하는 때보다 늦게 골라 주세요.</p> : null}
      <TextField label="장소 (없어도 돼요)" placeholder="학생회관 소극장" maxLength={100} value={place} onChange={(e) => set({ place: e.target.value })} />
      <label className={m.area}>설명 (없어도 돼요)<textarea rows={5} maxLength={1000} value={description} onChange={(e) => set({ description: e.target.value })} /></label>
      <label className={s.check} style={{ marginTop: 12 }}><input type="checkbox" checked={answerable} onChange={(e) => set({ answerable: e.target.checked })} />참석하는지 물어볼게요</label>
      {answerable ? <TextField label="언제까지 답을 받을까요? (없으면 시작할 때까지)" type="datetime-local" max={startsAt} value={answerUntil} onChange={(e) => set({ answerUntil: e.target.value })} /> : null}
      {badUntil ? <p className={m.error} role="alert">답을 받는 마감은 시작하기 전으로 골라 주세요.</p> : null}
    </ClubForm>
  );
}
