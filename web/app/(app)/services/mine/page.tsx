"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { deleteShowcase, getMyShowcases, type MyShowcase } from "@/lib/api";
import { attempt, reasonOf } from "@/lib/community";
import { categoryLabel, STATUS_LABELS } from "@/lib/showcase";
import { toast } from "@/lib/toast";
import s from "../services.module.css";

export default function MyServicesPage() {
  const [found, setFound] = useState<MyShowcase[] | null>(null), [error, setError] = useState("");
  const [asking, setAsking] = useState<MyShowcase | null>(null), [removing, setRemoving] = useState(false);
  useEffect(() => {
    let alive = true;
    getMyShowcases().then((list) => { if (alive) setFound(list); }, (err) => { if (alive) setError(reasonOf(err)); });
    return () => { alive = false; };
  }, []);
  async function remove(id: string) {
    setRemoving(true);
    if (await attempt(() => deleteShowcase(id))) {
      setFound((now) => now?.filter((it) => it.showcase.id !== id) ?? null);
      setAsking(null);
      toast("서비스를 지웠어요");
    }
    setRemoving(false);
  }
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} />
      <header className={c.head}>
        <h1>내 신청</h1>
        <Link href="/services/new" className={c.write}><Icon name="pen" size={20} />내 앱 올리기</Link>
      </header>
      {error ? <SectionFailed className={c.none} message={`신청을 불러오지 못했어요. ${error}`} />
        : !found ? <Waiting><ul className={s.rows}>{THREE.map((i) => <li key={i}><Skeleton w="4em" /><strong><Skeleton w="40%" /></strong><p><Skeleton w="75%" /></p><div className={s.rowActs}><Skeleton w="84px" h="44px" /><Skeleton w="72px" h="44px" /></div></li>)}</ul></Waiting>
        : !found.length ? <p className={c.none}>직접 만든 앱이나 사이트를 알려 보세요.</p>
        : (
          <ul className={s.rows}>
            {found.map((it) => (
              <li key={it.showcase.id}>
                <span className={ui.state}>{STATUS_LABELS[it.status]}</span>
                <strong>{it.showcase.name}</strong>
                <p>{categoryLabel(it.showcase.category)} · {it.showcase.summary}</p>
                {it.rejectReason ? <p data-reason>이유: {it.rejectReason}</p> : null}
                <div className={s.rowActs}>
                  {it.status === "APPROVED" ? <Link href={`/services/${it.showcase.id}`} className={ui.btn}>소개 보기</Link> : null}
                  <Link href={`/services/${it.showcase.id}/edit`} className={ui.btn}>고치기</Link>
                  <Button onClick={() => setAsking(it)}>지우기</Button>
                </div>
              </li>
            ))}
          </ul>
        )}
      <Dialog open={!!asking} onClose={() => setAsking(null)} title="이 서비스를 지울까요?" actions={<><Button onClick={() => setAsking(null)}>닫기</Button><Button variant="danger" disabled={removing} onClick={() => { if (asking) void remove(asking.showcase.id); }}>지우기</Button></>}>
        지우면 되돌릴 수 없어요.
      </Dialog>
    </div>
  );
}
