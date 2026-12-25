"use client";

import { useRouter } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { AttachmentField } from "@/components/community/AttachmentField";
import s from "@/components/inquiry/inquiry.module.css";
import { LeaveGuard } from "@/components/LeaveGuard";
import me from "@/components/me/me.module.css";
import { MenuSheet } from "@/components/me/MeMenu";
import { INQUIRIES } from "@/components/me/views";
import { ApiError, createInquiry, type Attachment, type InquiryEnvironment, type InquiryType } from "@/lib/api";
import { readEnvironment } from "@/lib/environment";
import { typeLabel, TYPES } from "@/lib/inquiry";
import { useKept } from "@/lib/kept";
import { toast, toastError } from "@/lib/toast";
import { GROUPS, InquiryFrame } from "../InquiryFrame";

const HINTS: Record<InquiryType, string> = { QUESTION: "궁금한 점이나 바라는 점을 적어 주세요.", BUG: "무엇을 하다가 어떻게 됐는지 적어 주세요." };
const LATER = "지금은 보내지 못했어요. 잠시 뒤 다시 시도해 주세요.";
const MAX_LENGTH = 2000;

export default function NewInquiryPage() {
  const router = useRouter(), title = useRef<HTMLHeadingElement>(null);
  const [type, setType] = useKept<InquiryType>("type", "QUESTION"), [content, setContent] = useKept("content", "");
  const [files, setFiles] = useKept<Attachment[]>("files", []), [uploading, setUploading] = useState(false), [sending, setSending] = useState(false);
  const [environment, setEnvironment] = useState<InquiryEnvironment | null>(() => (type === "BUG" ? readEnvironment() : null));
  const ready = content.trim() !== "" && !uploading && !sending;
  const pick = (next: InquiryType) => { setType(next); setEnvironment(next === "BUG" ? readEnvironment() : null); };
  useEffect(() => { title.current?.focus({ preventScroll: true }); }, []);

  async function send(e: React.FormEvent) {
    e.preventDefault();
    if (!ready) return;
    setSending(true);
    try {
      const { id } = await createInquiry({ type, content, imageFileIds: files.map((f) => f.id), environment });
      toast(type === "BUG" ? "오류 제보를 보냈어요" : "문의를 보냈어요");
      router.replace(`${INQUIRIES}/${id}`);
    } catch (err) {
      toastError(err instanceof ApiError && err.status < 500 ? err.message : LATER);
      setSending(false);
    }
  }
  const rows = environment ? [["브라우저", environment.client], ["기기 종류", environment.device], ["보던 화면", environment.screen]].filter(([, value]) => value) : [];
  return (
    <InquiryFrame current="ask">
      <MenuSheet groups={GROUPS} current="ask" title="문의하기" titleRef={title} />
      <p className={me.about}>보낸 문의와 답변은 내 문의에서 다시 볼 수 있어요.</p>
      <form className={s.form} onSubmit={(e) => void send(e)}>
        <LeaveGuard now={[content, files]} from={["", []]} />
        <div role="group" aria-labelledby="inquiry-type">
          <span id="inquiry-type" className={s.label}>종류</span>
          <div className={s.chips}>{TYPES.map((it) => <Chip key={it.value} selected={it.value === type} onClick={() => pick(it.value)}>{it.label}</Chip>)}</div>
        </div>
        <label><span className={s.label}>내용</span><textarea placeholder={HINTS[type]} maxLength={MAX_LENGTH} value={content} onChange={(e) => setContent(e.target.value)} /></label>
        <AttachmentField purpose="INQUIRY_IMAGE" photos files={files} onChange={setFiles} onBusy={setUploading} />
        {rows.length ? (
          <section className={s.sent}>
            <h2>함께 보내는 정보</h2>
            <p>오류를 찾는 데만 써요.</p>
            <dl>{rows.map(([name, value]) => <div key={name}><dt>{name}</dt><dd>{value}</dd></div>)}</dl>
          </section>
        ) : null}
        <Button type="submit" variant="main" disabled={!ready}>{sending ? "보내고 있어요" : `${typeLabel(type)} 보내기`}</Button>
      </form>
    </InquiryFrame>
  );
}
