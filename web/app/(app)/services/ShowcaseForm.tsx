"use client";

import { useRouter } from "next/navigation";
import { useRef, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { LeaveGuard } from "@/components/LeaveGuard";
import m from "@/components/market/market.module.css";
import { TextField } from "@/components/TextField";
import { createShowcase, putShowcase, uploadShowcaseImage, type MyShowcase } from "@/lib/api";
import { attempt } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { CATEGORIES } from "@/lib/showcase";
import { toast, toastError } from "@/lib/toast";
import { Poster } from "./Poster";
import s from "./services.module.css";

const IMAGE_TYPES = ["image/jpeg", "image/png", "image/webp"], IMAGE_LIMIT = 5 * 1024 * 1024;

/** 내 앱 올리기와 고치기. mine을 주면 고친다. 이미지는 고르는 대로 올리고, 신청할 때 붙인다. */
export function ShowcaseForm({ mine }: { mine?: MyShowcase }) {
  const router = useRouter(), picker = useRef<HTMLInputElement>(null), old = mine?.showcase;
  const [name, setName] = useKept("name", old?.name ?? ""), [summary, setSummary] = useKept("summary", old?.summary ?? "");
  const [description, setDescription] = useKept("description", old?.description ?? ""), [category, setCategory] = useKept("category", old?.category ?? null);
  const [maker, setMaker] = useKept("maker", old?.maker ?? ""), [color, setColor] = useKept("color", old?.color.toLowerCase() ?? "#a51c30");
  const [webUrl, setWebUrl] = useKept("webUrl", old?.webUrl ?? ""), [appUrl, setAppUrl] = useKept("appUrl", old?.appUrl ?? "");
  const [image, setImage] = useKept("image", old?.image ?? null);
  const [uploading, setUploading] = useState(false), [sending, setSending] = useState(false);
  const urls = [webUrl.trim(), appUrl.trim()].filter(Boolean), badUrl = urls.some((url) => !url.startsWith("https://"));
  const ready = !!name.trim() && !!summary.trim() && !!description.trim() && !!category && !!maker.trim() && urls.length > 0 && !badUrl && !uploading && !sending;

  async function pick(file: File) {
    if (!IMAGE_TYPES.includes(file.type) || file.size > IMAGE_LIMIT) return toastError("JPG, PNG, WebP 이미지를 5MB까지 올릴 수 있어요.");
    setUploading(true);
    await attempt(async () => setImage(await uploadShowcaseImage(file)));
    setUploading(false);
  }
  async function send(e: React.FormEvent) {
    e.preventDefault();
    if (!ready || !category) return;
    setSending(true);
    const body = { name, summary, description, category, maker, color, webUrl: webUrl.trim() || null, appUrl: appUrl.trim() || null, imageFileId: image?.id ?? null };
    if (await attempt(() => (old ? putShowcase(old.id, body) : createShowcase(body)))) {
      toast(old ? "고친 내용을 보냈어요. 다시 확인할게요." : "신청했어요. 확인하면 공개해요.");
      router.replace("/services/mine");
    } else setSending(false);
  }
  return (
    <form className={`${c.form} ${m.form}`} onSubmit={send}>
      <LeaveGuard now={[name, summary, description, maker, webUrl, appUrl, image, category, color]}
        from={[old?.name ?? "", old?.summary ?? "", old?.description ?? "", old?.maker ?? "", old?.webUrl ?? "", old?.appUrl ?? "", old?.image ?? null, old?.category ?? null, old?.color.toLowerCase() ?? "#a51c30"]} />
      <BackLink className={`${c.back} hit`} />
      <h1>{old ? "내 앱 고치기" : "내 앱 올리기"}</h1>
      {mine?.status === "APPROVED" ? <p className={m.tip}>고치면 다시 확인할 때까지 목록에서 잠시 빠져요.</p> : null}
      <TextField label="서비스 이름" maxLength={30} value={name} onChange={(e) => setName(e.target.value)} />
      <TextField label="한 줄 소개" maxLength={60} value={summary} onChange={(e) => setSummary(e.target.value)} />
      <label className={m.area}>자세한 소개<textarea maxLength={2000} rows={6} value={description} onChange={(e) => setDescription(e.target.value)} /></label>
      <h2>분야</h2>
      <div className={m.picks} role="group" aria-label="분야 고르기">{CATEGORIES.map((it) => <Chip key={it.value} selected={it.value === category} onClick={() => setCategory(it.value)}>{it.label}</Chip>)}</div>
      <TextField label="만든 사람이나 팀 이름" maxLength={30} value={maker} onChange={(e) => setMaker(e.target.value)} />
      <TextField label="웹 주소" type="url" placeholder="https://" maxLength={500} value={webUrl} onChange={(e) => setWebUrl(e.target.value)} />
      <TextField label="앱 주소" type="url" placeholder="https://" maxLength={500} value={appUrl} onChange={(e) => setAppUrl(e.target.value)} />
      {badUrl ? <p className={m.error} role="alert">https://로 시작하는 주소를 적어 주세요.</p> : <p className={m.tip}>웹과 앱 주소 가운데 하나만 있어도 돼요.</p>}
      <label className={s.color}>포스터 색<input type="color" value={color} onChange={(e) => setColor(e.target.value)} /></label>
      <div className={s.preview}><Poster showcase={{ name: name || "서비스 이름", color, image }} /></div>
      <div className={s.imageActs}>
        <Button disabled={uploading} onClick={() => picker.current?.click()}>{uploading ? "올리고 있어요" : image ? "이미지 바꾸기" : "이미지 넣기"}</Button>
        {image ? <Button onClick={() => setImage(null)}>이미지 빼기</Button> : null}
      </div>
      <input ref={picker} type="file" accept={IMAGE_TYPES.join()} hidden aria-label="소개 이미지 고르기" onChange={(e) => { const file = e.target.files?.[0]; e.target.value = ""; if (file) void pick(file); }} />
      <div className={`${c.dock} ${s.dock}`}><Button type="submit" variant="main" disabled={!ready}>{sending ? "보내고 있어요" : old ? "고친 내용 보내기" : "신청하기"}</Button></div>
    </form>
  );
}
