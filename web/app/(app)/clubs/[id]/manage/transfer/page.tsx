"use client";

import { useRouter } from "next/navigation";
import { use, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { TextField } from "@/components/TextField";
import { transferClub, type Club } from "@/lib/api";
import { attempt } from "@/lib/community";
import { toast } from "@/lib/toast";
import s from "../../../clubs.module.css";
import { ClubRowsSkeleton } from "../../../ClubSkeleton";
import { useConfirm } from "../../../useConfirm";
import { ManagedClub } from "../ManagedClub";

function Transfer({ club }: { club: Club }) {
  const router = useRouter(), [code, setCode] = useState(""), { ask, dialog } = useConfirm();
  const pass = () => ask({
    title: `${club.name} 운영을 넘길까요?`, desc: "넘기면 나는 운영진에서 빠져요. 부원 명단에도 없으면 동아리 채팅방에서도 나가요. 다시 맡으려면 새 운영진에게 넘겨받아야 해요.", label: "넘기기",
    run: () => attempt(async () => { await transferClub(club.id, code.trim()); toast("동아리를 넘겼어요"); router.replace(`/clubs/${club.id}`); }),
  });
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={`/clubs/${club.id}/manage`} />
      <h1>다음 운영진에게 넘기기</h1>
      <p className={s.note} style={{ marginBottom: 16 }}>받을 사람의 &quot;내 동아리&quot; 화면에 있는 코드를 적으면 내가 맡은 일이 바로 넘어가요.</p>
      <TextField label="받을 사람의 코드" maxLength={8} autoCapitalize="characters" autoComplete="off" value={code} onChange={(e) => setCode(e.target.value)} />
      <div className={s.acts}><Button disabled={code.trim().length !== 8} onClick={pass}>넘기기</Button></div>
      {dialog}
    </div>
  );
}

export default function TransferPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  return <ManagedClub id={id} waiting={<ClubRowsSkeleton />}>{(club) => <Transfer club={club} />}</ManagedClub>;
}
