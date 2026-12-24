"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { Dialog } from "@/components/Dialog";
import { LoadFailed } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { createClubChatRoom, deleteClubChatRoom, enterClubChatRoom, getClubChatRooms, renameClubChatRoom, type ClubChatRoom } from "@/lib/api";
import { attempt } from "@/lib/community";
import { toast } from "@/lib/toast";
import s from "../../clubs.module.css";
import { ClubRowsSkeleton } from "../../ClubSkeleton";
import { CLUB_CHAT } from "../../service";
import { useMemberPage } from "../../useMemberPage";

const MAX_NAME = 30;

export default function ClubRoomsPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), router = useRouter(), { found, error, busy, run } = useMemberPage(id, getClubChatRooms);
  const [name, setName] = useState(""), [entering, setEntering] = useState(false);
  const [renaming, setRenaming] = useState<ClubChatRoom | null>(null), [nextName, setNextName] = useState(""), [dropping, setDropping] = useState<ClubChatRoom | null>(null);
  if (error) return <LoadFailed title="채팅방을 불러오지 못했어요" desc={error} />;
  if (!found) return <ClubRowsSkeleton />;
  const { data: rooms, managed } = found;
  async function create(e: React.FormEvent) {
    e.preventDefault();
    if (await run(() => createClubChatRoom(id, name.trim()))) { setName(""); toast("채팅방을 만들었어요"); }
  }
  async function enter(room: ClubChatRoom) {
    setEntering(true);
    if (!await attempt(async () => router.push(`${CLUB_CHAT}/${(await enterClubChatRoom(id, room.id)).id}`))) setEntering(false);
  }
  async function rename() {
    if (renaming && await run(() => renameClubChatRoom(id, renaming.id, nextName.trim()))) { setRenaming(null); toast("이름을 바꿨어요"); }
  }
  async function drop() {
    if (dropping && await run(() => deleteClubChatRoom(id, dropping.id))) toast("채팅방을 없앴어요");
    setDropping(null);
  }
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} />
      <h1>채팅방</h1>
      <section className={s.section}>
        {rooms.length ? (
          <ul className={s.rows}>
            {rooms.map((it) => (
              <li key={it.id}>
                <div className={s.post}>
                  <strong>{it.name}</strong>
                  <small>{it.memberCount ? `${it.memberCount}명이 함께 있어요` : "먼저 들어가 이야기를 시작해 보세요"}</small>
                  <div className={s.acts} style={{ marginBottom: 0 }}>
                    {it.chatRoomId ? <Link href={`${CLUB_CHAT}/${it.chatRoomId}`} className={ui.btn}>대화 보기</Link> : <Button variant="main" disabled={entering} onClick={() => void enter(it)}>들어가기</Button>}
                    {managed ? <><Button onClick={() => { setNextName(it.name); setRenaming(it); }}>이름 바꾸기</Button><Button onClick={() => setDropping(it)}>없애기</Button></> : null}
                  </div>
                </div>
              </li>
            ))}
          </ul>
        ) : <p className={s.note}>{managed ? "채팅방을 만들면 부원이 들어와 이야기할 수 있어요." : "운영진이 채팅방을 만들면 여기에 보여요."}</p>}
      </section>
      {managed ? (
        <form className={s.section} onSubmit={(e) => void create(e)}>
          <h2>새 채팅방 만들기</h2>
          <TextField label="채팅방 이름" placeholder="공연 준비" maxLength={MAX_NAME} autoComplete="off" value={name} onChange={(e) => setName(e.target.value)} />
          <div className={s.acts}><Button type="submit" variant="main" disabled={busy || !name.trim()}>채팅방 만들기</Button></div>
        </form>
      ) : null}
      {renaming ? (
        <Sheet title="채팅방 이름 바꾸기" onClose={() => setRenaming(null)} action={<Button variant="main" disabled={busy || !nextName.trim()} onClick={() => void rename()}>이름 바꾸기</Button>}>
          <TextField label="채팅방 이름" maxLength={MAX_NAME} autoComplete="off" value={nextName} onChange={(e) => setNextName(e.target.value)} />
        </Sheet>
      ) : null}
      <Dialog open={!!dropping} onClose={() => setDropping(null)} title={`${dropping?.name ?? ""} 채팅방을 없앨까요?`} actions={<><Button onClick={() => setDropping(null)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void drop()}>없애기</Button></>}>
        들어와 있는 사람이 모두 나가고 지난 대화를 다시 볼 수 없어요.
      </Dialog>
    </div>
  );
}
