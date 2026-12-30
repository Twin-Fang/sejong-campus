import { Badge } from "@mantine/core";
import { useState } from "react";
import { Button } from "@/components/Button";
import { Attachments } from "@/components/community/Attachments";
import { Dialog } from "@/components/Dialog";
import { deleteReportedFeed, handleReport, reportedFileUrl, type AdminShared } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { AdminLink as Link } from "../AdminLink";
import { Deleted } from "../members/Deleted";
import s from "../members/members.module.css";
import { useFail } from "../useLoad";

/** 채팅으로 보낸 피드의 글이나 스토리. 신고가 없어도 여기서 숨기거나 지운다 */
export function Shared({ shared }: { shared: AdminShared }) {
  const [it, setIt] = useState(shared), [deleting, setDeleting] = useState(false), [busy, setBusy] = useState(false), fail = useFail();
  const label = it.type === "STORY" ? "스토리" : "글", target = { target: it.type, id: it.id, files: it.photo ? [it.photo] : [] };
  if (!it.memberId) return <p className={s.meta}>보낸 {label} · 지금은 사라졌어요</p>;
  async function run(work: () => Promise<unknown>, changed: Partial<AdminShared>, done: string) {
    setBusy(true);
    try {
      await work();
      setIt((now) => ({ ...now, ...changed }));
      toast(done);
    } catch (err) {
      const message = fail(err, "지금은 처리하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
    }
    setBusy(false);
  }
  return (
    <section aria-label={`보낸 ${label}`}>
      <div className={s.meta}>보낸 {label} · <Link href={it.official ? `/admin/accounts/${it.memberId}` : `/admin/members/${it.memberId}`}>{it.studentId} {it.name}</Link> {it.deletedAt ? <Deleted at={it.deletedAt} /> : null} {it.hidden ? <Badge color="crimson">숨긴 {label}</Badge> : null} {it.expired ? <Badge color="gray">24시간이 지났어요</Badge> : null}</div>
      {it.content ? <p>{it.content}</p> : null}
      <Attachments files={target.files} urlOf={(fileId) => reportedFileUrl(target, fileId)} />
      <div className={s.buttons}>
        {/* 단체의 것은 까닭을 적어 알려야 해서 공식 계정 화면에서 숨긴다 */}
        {it.deletedAt || it.official ? null : it.hidden ? <Button disabled={busy} onClick={() => void run(() => handleReport(target, "RESTORE"), { hidden: false }, "다시 보여요")}>{label} 다시 보이기</Button>
          : <Button disabled={busy} onClick={() => void run(() => handleReport(target, "HIDE"), { hidden: true }, "숨겼어요")}>{label} 숨기기</Button>}
        {!it.deletedAt || it.photo ? <Button disabled={busy} onClick={() => setDeleting(true)}>{label} 지우기</Button> : null}
      </div>
      <Dialog open={deleting} onClose={() => setDeleting(false)} title="완전히 지울까요?"
        actions={<><Button onClick={() => setDeleting(false)}>닫기</Button><Button variant="danger" onClick={() => { setDeleting(false); void run(() => deleteReportedFeed(target), { deletedAt: it.deletedAt ?? new Date().toISOString(), photo: null }, "지웠어요"); }}>지우기</Button></>}>
        사진도 함께 지우고 되돌릴 수 없어요.{it.official ? " 잠시 가리려면 공식 계정 화면에서 숨기세요." : " 잠시 가리려면 숨기기를 쓰세요."}
      </Dialog>
    </section>
  );
}
