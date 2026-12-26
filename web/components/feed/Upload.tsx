"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { FEED } from "@/app/(app)/community/service";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { WriterRow } from "@/components/official/WriterPicker";
import o from "@/components/official/official.module.css";
import { getMyOfficials, type FeedAudience, type FeedRatio, type MyOfficial } from "@/lib/api";
import { attempt } from "@/lib/community";
import { crop, MAX_ZOOM, pick, viewOf, type Picked } from "@/lib/crop";
import { keepAudience, lastAudience, ratioOf, RATIOS } from "@/lib/feed";
import { NEWS } from "@/lib/studentNews";
import { startUpload } from "@/lib/feedUpload";
import { useKept } from "@/lib/kept";
import { toastError } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { AudiencePicker } from "./AudiencePicker";
import s from "./feed.module.css";
import { Overlay } from "./Overlay";

const MAX = 10, TYPES = ["image/jpeg", "image/png", "image/webp"], STORY_RATIO = 9 / 16, STEP = 0.04;

/** 틀 안에서 사진을 옮기고 키워 자를 자리를 정한다. 마우스, 손가락, 화살표 키로 옮긴다 */
function Cropper({ picked, ratio, onChange }: { picked: Picked; ratio: number; onChange: (picked: Picked) => void }) {
  const fingers = useRef(new Map<number, { x: number; y: number }>()), view = viewOf(picked, ratio);
  const move = (dx: number, dy: number, zoom = picked.zoom) => onChange({ ...picked, x: view.x + dx, y: view.y + dy, zoom: Math.min(MAX_ZOOM, Math.max(1, zoom)) });
  const spread = () => { const [a, b] = [...fingers.current.values()]; return b ? Math.hypot(a.x - b.x, a.y - b.y) : 0; };
  function drag(e: React.PointerEvent<HTMLDivElement>) {
    const from = fingers.current.get(e.pointerId);
    if (!from) return;
    const before = spread(), { width, height } = e.currentTarget.getBoundingClientRect(), share = fingers.current.size;
    fingers.current.set(e.pointerId, { x: e.clientX, y: e.clientY });
    move(((from.x - e.clientX) / width / share) * view.width, ((from.y - e.clientY) / height / share) * view.height, before ? (picked.zoom * spread()) / before : undefined);
  }
  function key(e: React.KeyboardEvent) {
    const [dx, dy] = { ArrowLeft: [-1, 0], ArrowRight: [1, 0], ArrowUp: [0, -1], ArrowDown: [0, 1] }[e.key] ?? [];
    if (dx === undefined) return;
    e.preventDefault();
    move(dx * STEP, dy! * STEP);
  }
  const lift = (e: React.PointerEvent) => fingers.current.delete(e.pointerId);
  return (
    <>
      <div className={s.crop} tabIndex={0} role="group" aria-label="사진 자르기. 화살표 키로 옮겨요" onKeyDown={key} onPointerDown={(e) => { e.currentTarget.setPointerCapture(e.pointerId); fingers.current.set(e.pointerId, { x: e.clientX, y: e.clientY }); }} onPointerMove={drag} onPointerUp={lift} onPointerCancel={lift}>
        {/* eslint-disable-next-line @next/next/no-img-element -- 아직 올리지 않은 사진이다 */}
        <img src={picked.url} alt="고른 사진" draggable={false} style={{ width: `${100 / view.width}%`, height: `${100 / view.height}%`, left: `${50 - (view.x / view.width) * 100}%`, top: `${50 - (view.y / view.height) * 100}%` }} />
      </div>
      <input className={s.zoom} type="range" aria-label="사진 크기" min={1} max={MAX_ZOOM} step={0.01} value={picked.zoom} onChange={(e) => move(0, 0, Number(e.target.value))} />
    </>
  );
}

/** 올리기. 사진 고르기, 자르기, 글, 보일 사람을 한 창에서 한다 */
export function Upload() {
  const router = useRouter(), goBack = useGoBack(FEED), input = useRef<HTMLInputElement>(null), params = useSearchParams();
  const [to, setTo] = useState<"feed" | "story">(params.get("to") === "story" ? "story" : "feed");
  const [photos, setPhotos] = useState<Picked[]>([]), [at, setAt] = useState(0), [ratio, setRatio] = useState<FeedRatio>("PORTRAIT");
  const [text, setText] = useKept("text", ""), [say, setSay] = useKept("say", ""), [audience, setAudience] = useState<FeedAudience>(lastAudience);
  const [busy, setBusy] = useState(false), [asking, setAsking] = useState<"back" | "news" | null>(null), [over, setOver] = useState(false);
  // 처음은 늘 내 이름이다. 단체의 프로필에서 왔을 때만 주소의 단체가 골라져 있다
  const { value: managed } = useLoad(getMyOfficials), accounts = (managed ?? []).filter((it) => it.open);
  const [picked, setPicked] = useState<MyOfficial | null>(), account = picked === undefined ? accounts.find((it) => it.id === params.get("as")) ?? null : picked;
  const [confirming, setConfirming] = useState(false), [lost, setLost] = useState(false);
  const story = to === "story", size = story ? STORY_RATIO : ratioOf(ratio), shown = photos[at];
  // 창을 닫을 때 고른 사진을 놓아준다
  const opened = useRef(photos);
  useEffect(() => { opened.current = photos; });
  useEffect(() => () => opened.current.forEach((it) => URL.revokeObjectURL(it.url)), []);

  async function add(files: File[]) {
    if (!files.length || busy) return;
    if (photos.length + files.length > MAX) return toastError(`사진은 ${MAX}장까지 올릴 수 있어요.`);
    setBusy(true);
    const found = await Promise.all(files.map((file) => (TYPES.includes(file.type) ? pick(file).catch(() => null) : null)));
    const usable = found.filter((it) => it !== null);
    if (usable.length < files.length) toastError("JPG, PNG, WebP 사진을 골라 주세요.");
    if (usable.length) { setPhotos([...photos, ...usable]); setAt(photos.length); }
    setBusy(false);
  }
  function remove() {
    URL.revokeObjectURL(shown.url);
    setPhotos(photos.filter((it) => it !== shown));
    setAt(Math.max(0, at - 1));
  }
  function submit(e: React.FormEvent) {
    e.preventDefault();
    if (!shown || busy) return;
    if (account) setConfirming(true);
    else void send();
  }
  /** 쓰는 사이에 단체에서 빠졌으면 올리지 않고 알린다. 내 이름으로 저절로 바꾸지 않는다 */
  async function sendAsAccount() {
    setBusy(true);
    let mine: MyOfficial[] = [];
    const checked = await attempt(async () => { mine = await getMyOfficials(); });
    setBusy(false);
    setConfirming(false);
    if (!checked) return;
    if (mine.some((it) => it.id === account!.id && it.open)) await send();
    else setLost(true);
  }
  async function send() {
    setBusy(true);
    try {
      const blobs: Blob[] = [];
      for (const it of story ? [shown] : photos) blobs.push(await crop(it, size));
      if (!account) keepAudience(audience);
      if (startUpload({ to, blobs, content: (story ? say : text).trim(), ratio, audience, account })) return goBack();
      toastError("앞서 올리던 사진이 끝나면 올릴 수 있어요. 피드에서 확인해 주세요.");
    } catch (err) {
      toastError(err instanceof Error ? err.message : "사진을 준비하지 못했어요. 다시 시도해 주세요.");
    }
    setBusy(false);
  }
  const dirty = photos.length > 0 || !!text.trim() || !!say.trim(), leave = () => (dirty ? setAsking("back") : goBack());
  const goNews = () => router.replace(`${NEWS}/new`);
  const choose = () => input.current?.click();
  return (
    <Overlay label="사진 올리기" className={s.uploadOver} onClose={goBack} onAsk={leave}>
      <form className={s.upload} onSubmit={submit} onDragOver={(e) => { e.preventDefault(); setOver(true); }} onDragLeave={() => setOver(false)} onDrop={(e) => { e.preventDefault(); setOver(false); void add([...e.dataTransfer.files]); }}>
        <input ref={input} type="file" hidden multiple accept={TYPES.join()} aria-label="올릴 사진" onChange={(e) => { const files = [...(e.target.files ?? [])]; e.target.value = ""; void add(files); }} />
        <div className={s.canvas} data-over={over || undefined} style={{ "--ratio": size } as React.CSSProperties}>
          {shown ? (
            <div className={s.cropBox}>
              <Cropper picked={shown} ratio={size} onChange={(next) => setPhotos(photos.map((it) => (it === shown ? next : it)))} />
              {story && say ? <p className={s.say2}>{say}</p> : null}
              <button type="button" className={s.remove} aria-label="이 사진 빼기" onClick={remove}><Icon name="no" size={20} /></button>
            </div>
          ) : <button type="button" className={s.empty} disabled={busy} onClick={choose}><Icon name="photo" size={48} /><b>사진 고르기</b><span>{MAX}장까지 고를 수 있어요. 끌어다 놓아도 돼요.</span></button>}
        </div>
        <div className={s.fields}>
          <h2>사진 올리기</h2>
          <WriterRow accounts={accounts} value={account} onChange={setPicked} />
          <div className={c.tabs} role="group" aria-label="어디에 올릴까요?">
            <button type="button" aria-pressed={!story} onClick={() => setTo("feed")}>피드</button>
            <button type="button" aria-pressed={story} onClick={() => setTo("story")}>스토리</button>
          </div>
          {photos.length ? (
            <ul className={s.thumbs} aria-label="고른 사진">
              {/* eslint-disable-next-line @next/next/no-img-element -- 아직 올리지 않은 사진이다 */}
              {photos.map((it, i) => <li key={it.url}><button type="button" aria-label={`${i + 1}번째 사진`} aria-pressed={i === at} onClick={() => setAt(i)}><img src={it.url} alt="" /></button></li>)}
              {photos.length < MAX ? <li><button type="button" aria-label="사진 더 고르기" onClick={choose}><Icon name="plus" /></button></li> : null}
            </ul>
          ) : null}
          {story ? <p className={s.note}>24시간 동안만 보여요.{photos.length > 1 ? " 지금 보이는 사진 한 장만 올려요." : ""}</p> : photos.length ? (
            <div className={`${c.tabs} ${s.ratios}`} role="group" aria-label="사진 비율">
              {RATIOS.map((it) => <button key={it.value} type="button" aria-pressed={it.value === ratio} onClick={() => setRatio(it.value)}>{it.label}</button>)}
            </div>
          ) : null}
          {story ? <textarea key="story" className={s.edit} aria-label="한마디" placeholder="한마디를 적어 보세요" maxLength={100} rows={2} value={say} onChange={(e) => setSay(e.target.value)} />
            : <textarea key="feed" className={s.edit} aria-label="글" placeholder="어떤 사진인지 적어 보세요" maxLength={2000} rows={3} value={text} onChange={(e) => setText(e.target.value)} />}
          {account ? <div className={o.open}><b>모두에게 보여요</b><p>공식 계정의 {story ? "스토리는" : "글은"} 모든 학생이 볼 수 있어요. 누가 올렸는지는 같은 단체의 운영자만 알 수 있고 다른 학생에게는 보이지 않아요.</p></div> : <AudiencePicker value={audience} onChange={setAudience} />}
          <Link href={`${NEWS}/new`} replace className={o.row} onClick={(e) => { if (dirty) { e.preventDefault(); setAsking("news"); } }}><Icon name="ticket" /><span><b>기간과 장소가 있는 행사예요?</b><small>학생 소식에 올리면 날짜에 맞춰 찾을 수 있어요. 바로 보이지 않고 확인한 뒤에 올라가요.</small></span><Icon name="next" size={20} /></Link>
          <p className={s.note}>사진에 담긴 위치 정보는 지우고 올려요.</p>
          <div className={s.submit}><Button onClick={leave}>닫기</Button><Button type="submit" variant="danger" disabled={!shown || busy}>{account ? `${account.name} ${story ? "스토리에" : "이름으로"} 올리기` : accounts.length ? "내 이름으로 올리기" : "올리기"}</Button></div>
        </div>
      </form>
      <Dialog open={asking !== null} onClose={() => setAsking(null)} title="올리지 않고 나갈까요?" actions={<><Button onClick={() => setAsking(null)}>닫기</Button><Button variant="danger" onClick={asking === "news" ? goNews : goBack}>나가기</Button></>}>고른 사진과 적은 글이 사라져요.</Dialog>
      <Dialog open={confirming} onClose={() => setConfirming(false)} title={`${account?.name} 이름으로 올릴까요?`} actions={<><Button onClick={() => setConfirming(false)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void sendAsAccount()}>올리기</Button></>}>모든 학생에게 {account?.name} {story ? "스토리로 보여요." : "글로 보이고, 알림을 켠 학생에게 알려요."} 내 이름은 다른 학생에게 보이지 않아요.</Dialog>
      <Dialog open={lost} onClose={() => setLost(false)} title={`${account?.name} 이름으로 올릴 수 없어요`} actions={<><Button onClick={() => setLost(false)}>닫기</Button><Button variant="danger" onClick={() => { setPicked(null); setLost(false); }}>내 이름으로 바꾸기</Button></>}>조금 전에 운영자에서 빠졌거나 계정이 멈췄어요. 적은 글과 사진은 그대로 있어요. 내 이름으로 바꾸면 이어서 올릴 수 있어요.</Dialog>
    </Overlay>
  );
}
