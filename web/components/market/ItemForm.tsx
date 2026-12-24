"use client";

import { useRouter } from "next/navigation";
import { useRef, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { TextField } from "@/components/TextField";
import { createMarketItem, putMarketItem, uploadMarketImage, type AuthorDisplay, type BookCondition, type MarketDetail, type UploadedImage } from "@/lib/api";
import { attempt, DISPLAYS, myLabel } from "@/lib/community";
import { CONDITIONS } from "@/lib/market";
import { useMe } from "@/lib/me";
import { toastError } from "@/lib/toast";
import s from "./market.module.css";

const MAX_IMAGES = 5, MAX_PRICE = 1_000_000;
// 만나서 거래하므로 익명은 고를 수 없다. 서버도 막는다
const NAMED = DISPLAYS.filter((it) => it.value !== "ANONYMOUS");

/** 책 올리기와 고치기. detail을 주면 고친다. 사진은 고르는 대로 올리고, 글을 올릴 때 붙인다. */
export function ItemForm({ detail }: { detail?: MarketDetail }) {
  const me = useMe(), router = useRouter(), picker = useRef<HTMLInputElement>(null);
  const [title, setTitle] = useState(detail?.item.title ?? ""), [course, setCourse] = useState(detail?.item.course ?? "");
  const [price, setPrice] = useState(detail ? String(detail.item.price) : ""), [place, setPlace] = useState(detail?.item.place ?? "");
  const [condition, setCondition] = useState<BookCondition | null>(detail?.item.condition ?? null), [content, setContent] = useState(detail?.content ?? "");
  const [images, setImages] = useState<UploadedImage[]>(detail?.images ?? []), [display, setDisplay] = useState<AuthorDisplay>("PARTIAL");
  const [uploading, setUploading] = useState(false), [sending, setSending] = useState(false);
  const amount = Number(price), priced = price !== "" && amount <= MAX_PRICE;
  const ready = !!title.trim() && priced && !!condition && !!place.trim() && !!content.trim() && !uploading && !sending;

  async function addImages(files: File[]) {
    const room = MAX_IMAGES - images.length;
    if (files.length > room) toastError(`사진은 ${MAX_IMAGES}장까지 올릴 수 있어요.`);
    setUploading(true);
    for (const file of files.slice(0, room)) {
      // 한 장이 실패해도 나머지는 올린다
      await attempt(async () => { const added = await uploadMarketImage(file); setImages((now) => [...now, added]); });
    }
    setUploading(false);
  }
  async function send(e: React.FormEvent) {
    e.preventDefault();
    if (!ready || !condition) return;
    setSending(true);
    const body = { title, course, price: amount, condition, place, content, imageIds: images.map((it) => it.id) };
    let id = detail?.item.id;
    const ok = await attempt(async () => {
      if (id) await putMarketItem(id, body);
      else ({ id } = await createMarketItem({ ...body, authorDisplay: display }));
    });
    if (ok) router.replace(`/market/${id}`);
    else setSending(false);
  }
  return (
    <form className={`${c.form} ${s.form}`} onSubmit={send}>
      <BackLink className={`${c.back} hit`} />
      <h1>{detail ? "책 정보 고치기" : "책 올리기"}</h1>
      <ul className={s.uploads} aria-label="올린 사진">
        {images.map((it, i) => (
          <li key={it.id}>
            {/* eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */}
            <img src={it.url} alt={`올린 사진 ${i + 1}`} width={88} height={88} />
            <button type="button" aria-label={`사진 ${i + 1} 빼기`} onClick={() => setImages((now) => now.filter((other) => other.id !== it.id))}><Icon name="no" size={18} /></button>
          </li>
        ))}
        {images.length < MAX_IMAGES ? <li><button type="button" className={s.add} disabled={uploading} onClick={() => picker.current?.click()}>{uploading ? "올리는 중" : "사진 넣기"}<small>{images.length}/{MAX_IMAGES}</small></button></li> : null}
      </ul>
      <input ref={picker} type="file" accept="image/jpeg,image/png,image/webp" multiple hidden aria-label="책 사진 고르기" onChange={(e) => { const files = [...(e.target.files ?? [])]; e.target.value = ""; void addImages(files); }} />
      <p className={s.tip}>얼굴이나 이름, 연락처가 나온 사진은 올리지 마세요. 사진 주소를 아는 사람은 로그인하지 않아도 볼 수 있어요.</p>
      <TextField label="책 제목" maxLength={100} value={title} onChange={(e) => setTitle(e.target.value)} />
      <TextField label="과목 (안 적어도 돼요)" maxLength={50} value={course} onChange={(e) => setCourse(e.target.value)} />
      <TextField label="가격 (원)" inputMode="numeric" placeholder="0을 적으면 나눔이에요" value={price} onChange={(e) => setPrice(e.target.value.replace(/\D/g, "").slice(0, 7))} />
      {price !== "" && !priced ? <p className={s.error} role="alert">가격은 100만 원까지 적을 수 있어요.</p> : null}
      <h2>책 상태</h2>
      <div className={s.picks} role="group" aria-label="책 상태 고르기">{CONDITIONS.map((it) => <Chip key={it.value} selected={it.value === condition} onClick={() => setCondition(it.value)}>{it.label}</Chip>)}</div>
      <TextField label="만날 곳" placeholder="예: 학생회관 1층" maxLength={50} value={place} onChange={(e) => setPlace(e.target.value)} />
      <label className={s.area}>설명<textarea placeholder="몇 판인지, 필기나 찢어진 곳이 있는지 적어 주세요" maxLength={2000} rows={5} value={content} onChange={(e) => setContent(e.target.value)} /></label>
      {detail ? null : (
        <section className={c.display}>
          <h2>이름을 어떻게 보여 줄까요?</h2>
          <div className={c.seg} role="group" aria-label="이름 표시 고르기">{NAMED.map((it) => <button key={it.value} type="button" aria-pressed={it.value === display} onClick={() => setDisplay(it.value)}>{it.label}</button>)}</div>
          <b>{myLabel(me, display)}</b>
          <p>만나서 거래하는 곳이라 익명으로는 올릴 수 없어요. 올린 뒤에는 바꿀 수 없어요.</p>
        </section>
      )}
      <div className={c.dock}><Button type="submit" variant="main" disabled={!ready}>{sending ? "올리고 있어요" : detail ? "고친 내용 올리기" : "올리기"}</Button></div>
    </form>
  );
}
