"use client";

import { useRouter } from "next/navigation";
import { useRef, useState, type ReactNode } from "react";
import { BackLink, useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { LeaveGuard } from "@/components/LeaveGuard";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { TextField } from "@/components/TextField";
import { createMarketItem, putMarketItem, uploadMarketImage, type AuthorDisplay, type ItemCategory, type MarketDetail, type MarketType, type UploadedImage } from "@/lib/api";
import { attempt, DISPLAYS, myLabel } from "@/lib/community";
import { useKept } from "@/lib/kept";
import { CATEGORIES, typeOf, TYPES, won } from "@/lib/market";
import { useMe } from "@/lib/me";
import { toastError } from "@/lib/toast";
import { seoulTime } from "@/lib/when";
import n from "./item.module.css";
import s from "./trade.module.css";

const MAX_IMAGES = 5, MAX_PRICE = 100_000_000, MIN_PEOPLE = 2, MAX_PEOPLE = 100;
// 만나서 거래하므로 익명은 고를 수 없다. 서버도 막는다
const NAMED = DISPLAYS.filter((it) => it.value !== "ANONYMOUS");
/** 종류마다 묻는 말. 없는 칸은 묻지 않는다 */
const ASK: Record<MarketType, { title: string; price?: string; capacity?: string; deadline?: string; place: string; placeHint: string; photos?: boolean; contentHint: string }> = {
  USED_GOODS: { title: "제목", price: "가격", place: "만날 곳", placeHint: "예: 학생회관 1층", photos: true, contentHint: "얼마나 썼는지, 흠이 있는지 적어 주세요" },
  GROUP_BUY: { title: "무엇을 같이 살까요?", price: "1명이 낼 돈", capacity: "모을 인원 (나 포함)", deadline: "마감", place: "나눌 곳", placeHint: "예: 행복기숙사 1층 로비", photos: true, contentHint: "어떻게 나눌지 적어 주세요" },
  ERRAND: { title: "어떤 일을 부탁할까요?", price: "사례금", deadline: "언제까지", place: "어디에서 할까요?", placeHint: "예: 학생회관 택배 보관함", contentHint: "해야 할 일을 자세히 적어 주세요" },
};

/** 닫기, 화면 이름, 오른쪽의 할 일. 휴대폰에서는 서비스 머리줄을 대신한다 */
function FormBar({ title, children }: { title: string; children?: ReactNode }) {
  const goBack = useGoBack("/market");
  return <header className={n.formBar} data-own-bar=""><button type="button" aria-label="닫기" onClick={goBack}><Icon name="no" size={32} /></button><h1>{title}</h1>{children}</header>;
}

/** 고칠 글을 불러오는 동안의 화면 */
export function ItemFormSkeleton() {
  return (
    <div className={n.form} aria-busy="true">
      <FormBar title="글 고치기" />
      <Waiting><div className={n.fields}>{THREE.map((i) => <div key={i}><span className={n.label}><Skeleton w="5em" /></span><Skeleton h="52px" style={{ marginTop: 12 }} /></div>)}</div></Waiting>
    </div>
  );
}

/** 글 올리기와 고치기. 올릴 때는 chosen의 종류로 시작하고 없으면 먼저 묻는다. detail을 주면 그 글을 고친다. 사진은 고르는 대로 올리고, 글을 올릴 때 붙인다. */
export function ItemForm({ detail, chosen }: { detail?: MarketDetail; chosen?: MarketType }) {
  const old = detail?.item, me = useMe(), router = useRouter(), picker = useRef<HTMLInputElement>(null);
  const [type, setType] = useKept<MarketType | null>("type", old?.type ?? chosen ?? null);
  const [title, setTitle] = useKept("title", old?.title ?? ""), [course, setCourse] = useKept("course", old?.course ?? ""), [linkUrl, setLinkUrl] = useKept("linkUrl", old?.linkUrl ?? "");
  const [category, setCategory] = useKept<ItemCategory | null>("category", old?.category ?? null), [brandNew, setBrandNew] = useKept("brandNew", old?.brandNew ?? false);
  const [price, setPrice] = useKept("price", old ? String(old.price) : ""), [capacity, setCapacity] = useKept("capacity", old?.capacity ?? 4);
  const [when, setWhen] = useKept("when", old?.deadline ? seoulTime(old.deadline) : ""), [place, setPlace] = useKept("place", old?.place ?? ""), [content, setContent] = useKept("content", detail?.content ?? "");
  const [images, setImages] = useKept<UploadedImage[]>("images", detail?.images ?? []), [display, setDisplay] = useKept<AuthorDisplay>("display", "PARTIAL");
  const [free, setFree] = useKept("free", old?.type === "USED_GOODS" && old.price === 0);
  const [uploading, setUploading] = useState(false), [sending, setSending] = useState(false);

  // 고르는 칸은 고칠 때만 견준다. 새 글에서는 직접 적거나 넣은 것이 있을 때만 묻는다
  const guard = (
    <LeaveGuard now={[title, course, linkUrl, price, when, place, content, images, free, old && [category, brandNew, capacity]]}
      from={[old?.title ?? "", old?.course ?? "", old?.linkUrl ?? "", old ? String(old.price) : "", old?.deadline ? seoulTime(old.deadline) : "", old?.place ?? "", detail?.content ?? "", detail?.images ?? [], old?.type === "USED_GOODS" && old.price === 0, old && [old.category ?? null, old.brandNew ?? false, old.capacity ?? 4]]} />
  );
  if (!type) {
    return (
      <div className={c.form}>
        {guard}
        <BackLink className={`${c.back} hit`} home="/market" />
        <h1>무엇을 올릴까요?</h1>
        <ul className={s.kinds}>{TYPES.map((it) => <li key={it.value}><button type="button" onClick={() => setType(it.value)}><Icon name={it.icon} size={28} /><span><strong>{it.label}</strong><small>{it.desc}</small></span><Icon name="next" size={20} /></button></li>)}</ul>
      </div>
    );
  }
  const ask = ASK[type], kind = typeOf(type), given = type === "USED_GOODS" && free, amount = given ? 0 : Number(price), priced = !ask.price || given || (price !== "" && amount <= MAX_PRICE);
  const ready = !!title.trim() && priced && !!place.trim() && !!content.trim() && (type !== "USED_GOODS" || !!category) && (type !== "GROUP_BUY" || !!linkUrl.trim()) && (!ask.deadline || !!when) && !uploading && !sending;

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
    if (!ready || !type) return;
    setSending(true);
    const body = {
      type, category, title, course, price: ask.price ? amount : 0, brandNew, place, content, linkUrl: linkUrl.trim() || null, capacity: ask.capacity ? capacity : null,
      // 먼저 설치한 앱에서 고른 책 상태는 그대로 둔다
      condition: brandNew ? "LIKE_NEW" as const : old && !old.brandNew ? old.condition : "GOOD" as const,
      // 시간이 지난 글도 다른 내용은 고칠 수 있게, 바꾸지 않은 시각은 받은 그대로 보낸다
      deadline: !ask.deadline ? null : old?.deadline && when === seoulTime(old.deadline) ? old.deadline : new Date(`${when}:00+09:00`).toISOString(),
      imageIds: ask.photos || detail ? images.map((it) => it.id) : [],
    };
    let id = old?.id;
    const ok = await attempt(async () => {
      if (id) await putMarketItem(id, body);
      else ({ id } = await createMarketItem({ ...body, authorDisplay: display }));
    });
    if (ok) router.replace(`/market/${id}`);
    else setSending(false);
  }
  const chips = (label: string, items: { label: string; on: boolean; pick: () => void }[]) => <div className={n.chips} role="group" aria-label={label}>{items.map((it) => <Chip key={it.label} selected={it.on} onClick={it.pick}>{it.label}</Chip>)}</div>;
  const priceInput = (label?: string) => (
    <div className={n.money}>
      <TextField label={label ?? ""} aria-label={label ? undefined : ask.price} inputMode="numeric" disabled={given} placeholder="금액을 적어 주세요" value={given ? "0" : price && Number(price).toLocaleString("ko-KR")} onChange={(e) => setPrice(e.target.value.replace(/\D/g, "").slice(0, 9))} />
      <span aria-hidden="true">₩</span>
    </div>
  );
  return (
    <form className={n.form} onSubmit={send}>
      {guard}
      <FormBar title={detail ? "글 고치기" : `${kind.label} 글쓰기`}>{detail ? null : <button type="button" onClick={() => setType(null)}>종류 바꾸기</button>}</FormBar>
      <div className={n.fields}>
        {type === "ERRAND" ? <div className={s.warn}><Icon name="alert" /><p><b>이런 부탁은 올릴 수 없어요</b>대리 출석, 대리 시험, 과제 대행은 학교 규칙을 어기는 일이라 올리면 숨겨요.</p></div> : null}
        {ask.photos ? (
          <div>
            <ul className={n.uploads} aria-label="올린 사진">
              {images.length < MAX_IMAGES ? <li><button type="button" className={n.add} aria-label={`사진 넣기, ${MAX_IMAGES}장 중 ${images.length}장`} disabled={uploading} onClick={() => picker.current?.click()}><Icon name="camera" size={26} />{uploading ? "올리는 중" : `${images.length}/${MAX_IMAGES}`}</button></li> : null}
              {images.map((it, i) => (
                <li key={it.id}>
                  {/* eslint-disable-next-line @next/next/no-img-element -- 우리 API가 준 사진이라 Next 이미지 서버를 거치지 않는다 */}
                  <img src={it.url} alt={`올린 사진 ${i + 1}`} width={64} height={64} />
                  <button type="button" aria-label={`사진 ${i + 1} 빼기`} onClick={() => setImages((now) => now.filter((other) => other.id !== it.id))}><Icon name="no" size={14} /></button>
                </li>
              ))}
            </ul>
            <input ref={picker} type="file" accept="image/jpeg,image/png,image/webp" multiple hidden aria-label="사진 고르기" onChange={(e) => { const files = [...(e.target.files ?? [])]; e.target.value = ""; void addImages(files); }} />
            <p className={n.hint}>얼굴이나 이름, 연락처가 나온 사진은 올리지 마세요. 사진 주소를 아는 사람은 로그인하지 않아도 볼 수 있어요.</p>
          </div>
        ) : null}
        <TextField label={ask.title} placeholder="제목을 적어 주세요" maxLength={100} value={title} onChange={(e) => setTitle(e.target.value)} />
        {type === "USED_GOODS" ? (
          <>
            <div><p className={n.label}>분류</p>{chips("분류 고르기", CATEGORIES.map((it) => ({ label: it.label, on: it.value === category, pick: () => setCategory(it.value) })))}</div>
            {category === "BOOK" ? <TextField label="과목 (안 적어도 돼요)" maxLength={50} value={course} onChange={(e) => setCourse(e.target.value)} /> : null}
            <div><p className={n.label}>물건 상태</p>{chips("물건 상태 고르기", [{ label: "쓰던 물건", on: !brandNew, pick: () => setBrandNew(false) }, { label: "새 제품", on: brandNew, pick: () => setBrandNew(true) }])}</div>
          </>
        ) : null}
        <label>자세한 설명<textarea placeholder={ask.contentHint} maxLength={2000} value={content} onChange={(e) => setContent(e.target.value)} /></label>
        <div>
          {type === "USED_GOODS" ? <><p className={n.label}>{ask.price}</p>{chips("파는 방법 고르기", [{ label: "판매하기", on: !free, pick: () => setFree(false) }, { label: "나눔하기", on: free, pick: () => setFree(true) }])}{priceInput()}</> : priceInput(ask.price)}
          {price !== "" && !priced ? <p className={n.error} role="alert">금액은 1억 원까지 적을 수 있어요.</p> : null}
        </div>
        {ask.capacity ? (
          <div role="group" aria-label={ask.capacity}>
            <p className={n.label}>{ask.capacity}</p>
            <div className={n.stepper}>
              <button type="button" aria-label="한 명 줄이기" disabled={capacity <= MIN_PEOPLE} onClick={() => setCapacity(capacity - 1)}><Icon name="minus" size={20} /></button>
              <output>{capacity}명</output>
              <button type="button" aria-label="한 명 늘리기" disabled={capacity >= MAX_PEOPLE} onClick={() => setCapacity(capacity + 1)}><Icon name="plus" size={20} /></button>
            </div>
            {price && priced ? <p className={n.hint}>모두 모이면 {won(amount * capacity)}이에요.</p> : null}
          </div>
        ) : null}
        {ask.deadline ? <TextField label={ask.deadline} type="datetime-local" value={when} onChange={(e) => setWhen(e.target.value)} /> : null}
        {type === "GROUP_BUY" ? <TextField label="상품 링크" type="url" placeholder="판매 페이지 주소를 붙여 넣어 주세요" maxLength={500} value={linkUrl} onChange={(e) => setLinkUrl(e.target.value)} /> : null}
        <TextField label={ask.place} placeholder={ask.placeHint} maxLength={50} value={place} onChange={(e) => setPlace(e.target.value)} />
        {detail ? null : (
          <div>
            <p className={n.label}>이름을 어떻게 보여 줄까요?</p>
            {chips("이름 표시 고르기", NAMED.map((it) => ({ label: it.label, on: it.value === display, pick: () => setDisplay(it.value) })))}
            <b className={n.shown}>{myLabel(me, display)}</b>
            <p className={n.hint}>만나서 거래하는 곳이라 이름을 함께 보여 줘요. 올린 뒤에는 바꿀 수 없어요.</p>
          </div>
        )}
      </div>
      <div className={n.send}><Button type="submit" variant="main" disabled={!ready}>{sending ? "올리고 있어요" : detail ? "고친 내용 올리기" : "올리기"}</Button></div>
    </form>
  );
}
