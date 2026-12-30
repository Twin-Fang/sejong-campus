"use client";

import { Button, TextInput } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { searchCreditMembers, type CreditMember } from "@/lib/api";
import { toastError } from "@/lib/toast";
import { useAdmin } from "../adminMe";
import { AdminLink as Link } from "../AdminLink";
import { useFail } from "../useLoad";
import { AllHistories } from "./AllHistories";
import s from "./credits.module.css";
import { MemberCredit } from "./MemberCredit";
import { Stats } from "./Stats";
import { Summary } from "./Summary";

export default function CreditsPage() {
  const fail = useFail(), { owner } = useAdmin();
  const [query, setQuery] = useState("");
  const [asked, setAsked] = useState("");
  const [members, setMembers] = useState<CreditMember[] | null>(null);
  const [picked, setPicked] = useState<CreditMember | null>(null);
  const [busy, setBusy] = useState(false);
  const [grants, setGrants] = useState(0); // 모두에게 지급하면 내역을 다시 읽는다

  async function find(e: FormEvent) {
    e.preventDefault();
    const text = query.trim();
    setBusy(true);
    try {
      setMembers(text ? await searchCreditMembers(text) : null);
      setAsked(text);
      setPicked(null);
    } catch (err) {
      const message = fail(err);
      if (message) toastError(message);
    } finally {
      setBusy(false);
    }
  }
  return (
    <>
      <p className={s.lead}>학생의 크레딧을 확인하고 지급하거나 회수해요.{owner ? <> 주고 쓰는 금액은 <Link href="/admin/settings">설정</Link>의 크레딧 받기, 크레딧 미션, 크레딧 쓰기에서 바꾸고, 저장하면 학생 화면과 챗봇 안내에도 바로 반영돼요.</> : null}</p>
      <Summary onGranted={() => setGrants((n) => n + 1)} />
      <Stats key={`stats-${grants}`} />
      <form className={s.find} onSubmit={(e) => void find(e)}>
        <TextInput label="학번이나 이름" value={query} onChange={(e) => setQuery(e.currentTarget.value)} />
        <Button type="submit" loading={busy}>찾기</Button>
      </form>
      {members && !members.length ? <p role="status">찾지 못했어요. 학번이나 이름의 앞부분을 확인해 주세요.</p> : null}
      {members?.length ? (
        <ul className={s.members}>
          {members.map((m) => (
            <li key={m.id}>
              <Button variant={picked?.id === m.id ? "light" : "default"} aria-pressed={picked?.id === m.id} onClick={() => setPicked(m)}>{m.name} · {m.studentId}</Button>
            </li>
          ))}
        </ul>
      ) : null}
      {picked ? (
        <>
          <Button className={s.back} variant="subtle" onClick={() => setPicked(null)}>내역 목록으로 돌아가기</Button>
          <MemberCredit key={`${picked.id}-${grants}`} member={picked} />
        </>
      ) : <AllHistories key={`${asked}-${grants}`} query={asked} onPick={setPicked} />}
    </>
  );
}
