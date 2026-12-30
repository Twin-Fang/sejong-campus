"use client";

import { Button, Modal, SegmentedControl, TextInput } from "@mantine/core";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { deleteMemberPhoto, suspendMember, withdrawMember, type AdminMember, type SuspensionScope } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { useAdmin } from "../../adminMe";
import { AdminLink as Link } from "../../AdminLink";
import { useFail } from "../../useLoad";
import { SCOPE } from "../format";
import s from "../members.module.css";

const FOREVER = "0";
const DAYS = [{ value: "1", label: "1일" }, { value: "7", label: "7일" }, { value: "30", label: "30일" }, { value: FOREVER, label: "영구" }];

/** 회원에게 하는 일. 정지는 까닭을, 탈퇴는 학번을 적어야 누를 수 있다. */
export function MemberActions({ member, onChanged }: { member: AdminMember; onChanged: () => void }) {
  const router = useRouter();
  const fail = useFail(), { can } = useAdmin();
  const [open, setOpen] = useState<"suspend" | "withdraw" | "photo" | null>(null);
  const [busy, setBusy] = useState(false);
  const [scope, setScope] = useState<SuspensionScope>("COMMUNITY");
  const [days, setDays] = useState("7");
  const [reason, setReason] = useState("");
  const [typed, setTyped] = useState("");

  const show = (next: typeof open) => { setReason(""); setTyped(""); setOpen(next); };
  async function run(work: () => Promise<unknown>, done: string, after: () => void) {
    setBusy(true);
    try {
      await work();
      setOpen(null);
      toast(done);
      after();
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    } finally {
      setBusy(false);
    }
  }
  const suspend = () => run(() => suspendMember(member.id, { scope, days: days === FOREVER ? null : Number(days), reason: reason.trim() }), "정지했어요", onChanged);
  const withdraw = () => run(() => withdrawMember(member.id, typed.trim()), "탈퇴시켰어요", () => router.replace("/admin/members"));

  const deletePhoto = () => run(() => deleteMemberPhoto(member.id), "사진을 지웠어요", onChanged);

  return (
    <div className={s.acts}>
      {can("SUPPORT") ? <Button component={Link} href={`/admin/support/${member.id}`} variant="default">메시지 보내기</Button> : null}
      {member.photoUrl && can("MEMBER_PHOTO") ? <Button variant="default" onClick={() => show("photo")}>프로필 사진 지우기</Button> : null}
      {can("MEMBER_SUSPEND") ? <Button variant="default" onClick={() => show("suspend")}>정지하기</Button> : null}
      {can("MEMBER_WITHDRAW") ? <Button variant="light" onClick={() => show("withdraw")}>탈퇴시키기</Button> : null}

      <Modal opened={open === "suspend"} onClose={() => setOpen(null)} title={`${member.name} 님을 정지할까요?`} centered closeButtonProps={{ "aria-label": "닫기" }}>
        <div className={s.form}>
          <div><p>막을 범위</p><SegmentedControl fullWidth aria-label="막을 범위" value={scope} onChange={(x) => setScope(x as SuspensionScope)} data={Object.entries(SCOPE).map(([value, label]) => ({ value, label }))} /></div>
          <div><p>기간</p><SegmentedControl fullWidth aria-label="기간" value={days} onChange={setDays} data={DAYS} /></div>
          <TextInput label="정지하는 까닭" maxLength={200} value={reason} onChange={(e) => setReason(e.currentTarget.value)} />
          <div className={s.confirm}>
            <Button variant="default" onClick={() => setOpen(null)}>닫기</Button>
            <Button loading={busy} disabled={!reason.trim()} onClick={() => void suspend()}>정지하기</Button>
          </div>
        </div>
      </Modal>
      <Modal opened={open === "photo"} onClose={() => setOpen(null)} title={`${member.name} 님의 프로필 사진을 지울까요?`} centered closeButtonProps={{ "aria-label": "닫기" }}>
        <div className={s.form}>
          <span>지우면 학생이 고른 캐릭터가 보여요. 학생은 사진을 다시 올릴 수 있어요.</span>
          <div className={s.confirm}>
            <Button variant="default" onClick={() => setOpen(null)}>닫기</Button>
            <Button loading={busy} onClick={() => void deletePhoto()}>사진 지우기</Button>
          </div>
        </div>
      </Modal>
      <Modal opened={open === "withdraw"} onClose={() => setOpen(null)} title={`${member.name} 님을 탈퇴시킬까요?`} centered closeButtonProps={{ "aria-label": "닫기" }}>
        <div className={s.form}>
          <span>저장된 데이터를 모두 지우고 되돌릴 수 없어요. 다시 가입하지 못하게 하려면 먼저 서비스 전체를 정지해 주세요.</span>
          <TextInput label={`확인하려면 학번을 적어 주세요 (${member.studentId})`} inputMode="numeric" autoComplete="off" value={typed} onChange={(e) => setTyped(e.currentTarget.value)} />
          <div className={s.confirm}>
            <Button variant="default" onClick={() => setOpen(null)}>닫기</Button>
            <Button loading={busy} disabled={typed.trim() !== member.studentId} onClick={() => void withdraw()}>탈퇴시키기</Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
