"use client";

import { Button, TextInput } from "@mantine/core";
import Link from "next/link";
import { useState, type FormEvent } from "react";
import { searchCreditMembers, type CreditMember } from "@/lib/api";
import { toast } from "@/lib/toast";
import { useFail } from "../useLoad";
import s from "./credits.module.css";
import { MemberCredit } from "./MemberCredit";

export default function CreditsPage() {
  const fail = useFail();
  const [query, setQuery] = useState("");
  const [members, setMembers] = useState<CreditMember[] | null>(null);
  const [picked, setPicked] = useState<CreditMember | null>(null);
  const [busy, setBusy] = useState(false);

  async function find(e: FormEvent) {
    e.preventDefault();
    if (!query.trim()) return;
    setBusy(true);
    try {
      const found = await searchCreditMembers(query.trim());
      setMembers(found);
      setPicked(found.length === 1 ? found[0] : null);
    } catch (err) {
      const message = fail(err);
      if (message) toast(message);
    } finally {
      setBusy(false);
    }
  }
  return (
    <>
      <p className={s.lead}>학생의 크레딧을 확인하고 지급하거나 회수해요. 가입 크레딧은 <Link href="/admin/settings">설정</Link>에서 바꿔요.</p>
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
      {picked ? <MemberCredit key={picked.id} member={picked} /> : null}
    </>
  );
}
