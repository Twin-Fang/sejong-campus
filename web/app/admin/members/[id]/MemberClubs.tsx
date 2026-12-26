import { Button, NativeSelect } from "@mantine/core";
import { useCallback, useState } from "react";
import { addAdminClubMembers, getAdminMemberClubs, getClubs, removeAdminClubMember, type AdminMember } from "@/lib/api";
import { GRADE_LABELS } from "@/lib/club";
import { toast, toastError } from "@/lib/toast";
import { useFail, useLoad } from "../../useLoad";
import s from "../members.module.css";

/** 한 학생이 부원인 동아리를 보고 넣고 뺀다. 운영진인 동아리는 보기만 하고, 동아리 화면에서 뺀다 */
export function MemberClubs({ member }: { member: AdminMember }) {
  const fail = useFail(), all = useLoad(getClubs), mine = useLoad(useCallback(() => getAdminMemberClubs(member.id), [member.id]));
  const [clubId, setClubId] = useState(""), [busy, setBusy] = useState(false);
  async function act(action: () => Promise<unknown>, done: string) {
    setBusy(true);
    try {
      await action();
      await mine.reload();
      toast(done);
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    }
    setBusy(false);
  }
  if (mine.error || all.error) return <p role="alert">{mine.error || all.error}</p>;
  if (!mine.data || !all.data) return <p role="status">불러오고 있어요</p>;
  const { joined, managed } = mine.data, others = all.data.filter((it) => !joined.some((club) => club.clubId === it.id));
  return (
    <>
      {joined.length + managed.length ? null : <p className={s.empty}>동아리에 넣으면 여기에 보여요</p>}
      <ul className={s.list}>
        {managed.map((it) => <li key={`manager ${it.clubId}`}>{it.name} · {GRADE_LABELS[it.grade]}</li>)}
        {joined.map((it) => <li key={it.clubId} className={s.row}><span>{it.name} · 부원</span><Button size="compact-md" variant="default" disabled={busy} onClick={() => void act(() => removeAdminClubMember(it.clubId, member.id), "부원에서 뺐어요")}>부원에서 빼기</Button></li>)}
      </ul>
      <form className={s.search} onSubmit={(e) => { e.preventDefault(); void act(() => addAdminClubMembers(clubId, [member.studentId]), "부원으로 넣었어요").then(() => setClubId("")); }}>
        <NativeSelect aria-label="넣을 동아리" value={clubId} onChange={(e) => setClubId(e.currentTarget.value)} data={[{ value: "", label: "동아리를 골라 주세요" }, ...others.map((it) => ({ value: it.id, label: it.name }))]} />
        <Button type="submit" disabled={busy || !clubId}>부원으로 넣기</Button>
      </form>
    </>
  );
}
