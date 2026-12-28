"use client";

import { useRouter } from "next/navigation";
import { use } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Face } from "@/components/Face";
import { getClubMembers, removeClubMember, type ClubPerson } from "@/lib/api";
import { GRADE_LABELS } from "@/lib/club";
import { attempt } from "@/lib/community";
import { toast } from "@/lib/toast";
import s from "../../clubs.module.css";
import { ClubFailed } from "../../ClubFailed";
import { ClubRowsSkeleton } from "../../ClubSkeleton";
import { useConfirm } from "../../useConfirm";
import { useMemberPage } from "../../useMemberPage";

const Person = ({ person }: { person: ClubPerson }) => (
  <li><div className={s.club}><Face code={person.avatar} photo={person.photoUrl} size={40} /><span><strong>{person.name}</strong><small>{[person.grade && GRADE_LABELS[person.grade], person.studentId, person.mine ? "나" : ""].filter(Boolean).join(" · ")}</small></span></div></li>
);

export default function ClubMembersPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), router = useRouter(), { found, failure } = useMemberPage(id, getClubMembers), { ask, dialog } = useConfirm();
  if (failure) return <ClubFailed failure={failure} what="부원 명단을" />;
  if (!found) return <ClubRowsSkeleton />;
  const { data: { managers, members }, managed, joined } = found;
  const leave = () => ask({
    title: "동아리에서 빠질까요?", label: "빠지기", desc: managed ? "부원 명단에서만 빠지고 운영진은 그대로예요." : "이 동아리의 채팅방에서도 모두 나가요. 행사에 낸 신청서와 참가비 기록은 남아요. 운영진이 다시 넣을 수 있어요.",
    run: () => attempt(async () => { await removeClubMember(id, "me"); toast("부원에서 빠졌어요"); router.replace(`/clubs/${id}`); }),
  });
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={`/clubs/${id}`} />
      <h1>부원</h1>
      <section className={s.section}>
        <h2>운영진 <small>{managers.length}</small></h2>
        <ul className={s.rows}>{managers.map((it) => <Person key={it.id} person={it} />)}</ul>
      </section>
      <section className={s.section}>
        <h2>부원 <small>{members.length}</small></h2>
        {members.length ? <ul className={s.rows}>{members.map((it) => <Person key={it.id} person={it} />)}</ul> : <p className={s.note}>부원이 들어오면 여기에 보여요.</p>}
        {joined ? <div className={s.acts}><Button onClick={leave}>동아리에서 빠지기</Button></div> : null}
      </section>
      {dialog}
    </div>
  );
}
