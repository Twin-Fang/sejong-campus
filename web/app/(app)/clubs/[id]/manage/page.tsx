"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { deleteClubPost, transferClub, type Club, type ClubPost, type ClubPostType, type ClubRecruit } from "@/lib/api";
import { recruitLabel, seoulToday } from "@/lib/club";
import { attempt } from "@/lib/community";
import { md } from "@/lib/notice";
import { toast } from "@/lib/toast";
import { seoulDate } from "@/lib/when";
import s from "../../clubs.module.css";
import { ClubRowsSkeleton } from "../../ClubSkeleton";
import { MemberLinks } from "../../MemberLinks";
import { ManagedClub } from "./ManagedClub";

const GROUPS: { type: ClubPostType; title: string; empty: string; write: string }[] = [
  { type: "RECRUIT", title: "모집 글", empty: "모집 글을 올리면 동아리 목록 맨 위에 보여요.", write: "모집 글 쓰기" },
  { type: "NEWS", title: "소식", empty: "공연, 전시, 행사를 알려 보세요.", write: "소식 쓰기" },
];

function Manage({ club, setClub }: { club: Club; setClub: (club: Club) => void }) {
  const router = useRouter(), [today] = useState(seoulToday);
  const [dropping, setDropping] = useState<ClubPost | null>(null), [passing, setPassing] = useState(false), [code, setCode] = useState(""), [busy, setBusy] = useState(false);
  const base = `/clubs/${club.id}/manage`;
  async function drop(post: ClubPost) {
    setBusy(true);
    if (await attempt(() => deleteClubPost(club.id, post.id))) {
      setClub({ ...club, posts: club.posts.filter((it) => it.id !== post.id) });
      setDropping(null);
      toast("글을 지웠어요");
    }
    setBusy(false);
  }
  async function pass() {
    setBusy(true);
    if (await attempt(() => transferClub(club.id, code.trim()))) {
      toast("동아리를 넘겼어요");
      router.replace(`/clubs/${club.id}`);
    } else setBusy(false);
    setPassing(false);
  }
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} />
      <h1>{club.name} 관리</h1>
      <div className={s.acts}><Link href={`${base}/introduction`} className={ui.btn}>소개 고치기</Link><Link href={`/clubs/${club.id}`} className={ui.btn}>학생이 보는 화면</Link></div>
      <MemberLinks clubId={club.id} />
      {GROUPS.map((group) => {
        const posts = club.posts.filter((it) => it.type === group.type);
        return (
          <section key={group.type} className={s.section}>
            <h2>{group.title}</h2>
            {posts.length ? (
              <ul className={s.rows}>
                {posts.map((it) => (
                  <li key={it.id}>
                    <div className={s.post}>
                      <strong>{it.title}</strong>
                      <small>{it.recruitStatus ? recruitLabel({ status: it.recruitStatus, startsOn: it.startsOn, endsOn: it.endsOn } as ClubRecruit, today) : `${md(seoulDate(it.createdAt))}에 올렸어요`}</small>
                      {it.hidden ? <small>지금은 운영진만 볼 수 있어요.</small> : null}
                      <div className={s.acts} style={{ marginBottom: 0 }}><Link href={`${base}/posts/${it.id}`} className={ui.btn}>고치기</Link><Button onClick={() => setDropping(it)}>지우기</Button></div>
                    </div>
                  </li>
                ))}
              </ul>
            ) : <p className={s.note}>{group.empty}</p>}
            <div className={s.acts}><Link href={`${base}/posts/new?type=${group.type}`} className={ui.btn}>{group.write}</Link></div>
          </section>
        );
      })}
      <section className={s.section}>
        <h2>다음 운영진에게 넘기기</h2>
        <p className={s.note}>받을 사람의 &quot;내 동아리&quot; 화면에 있는 코드를 적으면 바로 넘어가요.</p>
        <TextField label="받을 사람의 코드" maxLength={8} autoCapitalize="characters" autoComplete="off" value={code} onChange={(e) => setCode(e.target.value)} />
        <div className={s.acts}><Button disabled={code.trim().length !== 8} onClick={() => setPassing(true)}>넘기기</Button></div>
      </section>
      <Dialog open={!!dropping} onClose={() => setDropping(null)} title="이 글을 지울까요?" actions={<><Button onClick={() => setDropping(null)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => { if (dropping) void drop(dropping); }}>지우기</Button></>}>
        지우면 되돌릴 수 없어요.
      </Dialog>
      <Dialog open={passing} onClose={() => setPassing(false)} title={`${club.name} 운영을 넘길까요?`} actions={<><Button onClick={() => setPassing(false)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void pass()}>넘기기</Button></>}>
        넘기면 나는 운영진에서 빠져요. 부원 명단에도 없으면 동아리 채팅방에서도 나가요. 다시 맡으려면 새 운영진에게 넘겨받아야 해요.
      </Dialog>
    </div>
  );
}

export default function ManagePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params);
  return <ManagedClub id={id} waiting={<ClubRowsSkeleton />}>{(club, setClub) => <Manage club={club} setClub={setClub} />}</ManagedClub>;
}
