"use client";

import { useMediaQuery } from "@mantine/hooks";
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { FEED } from "@/app/(app)/community/service";
import { Avatar } from "@/components/Avatar";
import { useGoBack } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { useAskLeave } from "@/components/LeaveGuard";
import { OfficialLogo } from "@/components/official/OfficialLogo";
import { WriterSheet } from "@/components/official/WriterPicker";
import o from "@/components/official/official.module.css";
import { getMyOfficials, type FeedAudience, type FeedRatio, type MyOfficial } from "@/lib/api";
import { attempt } from "@/lib/community";
import { crop, MAX_ZOOM, PHOTO_TYPES, pick, viewOf, type Picked } from "@/lib/crop";
import { keepAudience, lastAudience, ratioOf, RATIOS } from "@/lib/feed";
import { NEWS } from "@/lib/studentNews";
import { startUpload } from "@/lib/feedUpload";
import { useKept } from "@/lib/kept";
import { useMe } from "@/lib/me";
import { BLANK, compose, STORY_RATIO, stickerBody, type Art } from "@/lib/story";
import { toastError } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import { AudiencePicker } from "./AudiencePicker";
import s from "./feed.module.css";
import { Glyph } from "./Glyph";
import { Overlay } from "./Overlay";
import { StoryEditor, StoryPreview } from "./StoryEditor";

const MAX = 10, STEP = 0.04;

/** 자를 자리만큼만 보이게 놓은 사진 */
function Cut({ picked, ratio }: { picked: Picked; ratio: number }) {
  const view = viewOf(picked, ratio);
  // eslint-disable-next-line @next/next/no-img-element -- 아직 올리지 않은 사진이다
  return <img src={picked.url} alt="고른 사진" draggable={false} style={{ width: `${100 / view.width}%`, height: `${100 / view.height}%`, left: `${50 - (view.x / view.width) * 100}%`, top: `${50 - (view.y / view.height) * 100}%` }} />;
}

/** 틀 안에서 사진을 옮기고 키워 자를 자리를 정한다. 마우스, 손가락, 화살표 키로 옮긴다. zooming이면 크기 막대를 보인다 */
function Cropper({ picked, ratio, zooming, onChange }: { picked: Picked; ratio: number; zooming: boolean; onChange: (picked: Picked) => void }) {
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
        <Cut picked={picked} ratio={ratio} />
      </div>
      {zooming ? <input className={s.zoom} type="range" aria-label="사진 크기" min={1} max={MAX_ZOOM} step={0.01} value={picked.zoom} onChange={(e) => move(0, 0, Number(e.target.value))} /> : null}
    </>
  );
}

type Tool = "ratio" | "zoom" | "list";
/** 두 번 누른 "다음"이 그 자리에 나온 "올리기"까지 누르지 않게 한다 */
const SETTLE_MS = 500;

/** 올리기. 사진 고르기, 자르기, 글쓰기의 차례로 한다. 스토리는 자른 뒤에 꾸민다 */
export function Upload() {
  const goBack = useGoBack(FEED), input = useRef<HTMLInputElement>(null), params = useSearchParams();
  const [to, setTo] = useState<"feed" | "story">(params.get("to") === "story" ? "story" : "feed");
  const [photos, setPhotos] = useState<Picked[]>([]), [at, setAt] = useState(0), [ratio, setRatio] = useState<FeedRatio>("PORTRAIT");
  const [text, setText] = useKept("text", ""), [say, setSay] = useKept("say", ""), [audience, setAudience] = useState<FeedAudience>(lastAudience);
  const [stage, setStage] = useState<"crop" | "edit" | "write">("crop"), [art, setArt] = useState<Art>(BLANK), [tool, setTool] = useState<Tool | null>(null), movedAt = useRef(0);
  const [busy, setBusy] = useState(false), [over, setOver] = useState(false);
  // 처음은 늘 내 이름이다. 단체의 프로필에서 왔을 때만 주소의 단체가 골라져 있다
  const { value: managed } = useLoad(getMyOfficials), accounts = (managed ?? []).filter((it) => it.open);
  const [picked, setPicked] = useState<MyOfficial | null>(), account = picked === undefined ? accounts.find((it) => it.id === params.get("as")) ?? null : picked;
  const [confirming, setConfirming] = useState(false), [lost, setLost] = useState(false), [naming, setNaming] = useState(false);
  const me = useMe(), phone = useMediaQuery("(max-width: 760px)");
  const story = to === "story", size = story ? STORY_RATIO : ratioOf(ratio), shown = photos[at], step = shown ? stage : "pick";
  // 창을 닫을 때 고른 사진을 놓아준다
  const opened = useRef(photos);
  useEffect(() => { opened.current = photos; });
  useEffect(() => () => opened.current.forEach((it) => URL.revokeObjectURL(it.url)), []);

  async function add(files: File[]) {
    if (!files.length || busy) return;
    if (photos.length + files.length > MAX) return toastError(`사진은 ${MAX}장까지 올릴 수 있어요.`);
    setBusy(true);
    const found = await Promise.all(files.map((file) => (PHOTO_TYPES.includes(file.type) ? pick(file).catch(() => null) : null)));
    const usable = found.filter((it) => it !== null);
    if (usable.length < files.length) toastError("JPG, PNG, WebP 사진을 골라 주세요.");
    if (usable.length) { setPhotos([...photos, ...usable]); setAt(photos.length); }
    setBusy(false);
  }
  function remove() {
    URL.revokeObjectURL(shown.url);
    setPhotos(photos.filter((it) => it !== shown));
    setAt(Math.max(0, at - 1));
    if (photos.length === 1) setTool(null);
  }
  function submit(e: React.FormEvent) {
    e.preventDefault();
    if (step !== "write" || busy || e.timeStamp - movedAt.current < SETTLE_MS) return;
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
      if (story) blobs.push(await compose(shown, art));
      else for (const it of photos) blobs.push(await crop(it, size));
      if (!account) keepAudience(audience);
      if (startUpload({ to, blobs, content: (story ? say : text).trim(), ratio, audience, account, stickers: story ? art.items.flatMap((it) => (it.kind === "sticker" ? [stickerBody(it)] : [])) : [] })) return goBack();
      toastError("앞서 올리던 사진이 끝나면 올릴 수 있어요. 피드에서 확인해 주세요.");
    } catch (err) {
      toastError(err instanceof Error ? err.message : "사진을 준비하지 못했어요. 다시 시도해 주세요.");
    }
    setBusy(false);
  }
  const { dialog } = useAskLeave(!busy && (photos.length > 0 || !!text.trim() || !!say.trim()), "올리지 않고 나갈까요?", "고른 사진과 적은 글이 사라져요.");
  const choose = () => input.current?.click(), what = story ? "스토리" : "게시물";
  const toggle = (name: Tool) => setTool(tool === name ? null : name);
  const toolButton = (name: Tool, label: string, glyph: "ratio" | "zoom" | "stack") => <button type="button" className={s.tool} data-tool={name} aria-label={label} aria-expanded={tool === name} onClick={() => toggle(name)}><Glyph name={glyph} size={16} /></button>;
  return (
    <Overlay label="사진 올리기" className={s.uploadOver} onClose={goBack} onAsk={goBack}>
      <button type="button" className={s.close} aria-label="닫기" onClick={goBack}><Glyph name="close" size={18} /></button>
      <form className={s.upload} data-step={step} data-story={story ? "" : undefined} onSubmit={submit} onDragOver={(e) => { e.preventDefault(); setOver(true); }} onDragLeave={() => setOver(false)} onDrop={(e) => { e.preventDefault(); setOver(false); void add([...e.dataTransfer.files]); }}>
        <input ref={input} type="file" hidden multiple accept={PHOTO_TYPES.join()} aria-label="올릴 사진" onChange={(e) => { const files = [...(e.target.files ?? [])]; e.target.value = ""; void add(files); }} />
        {step === "edit" ? <StoryEditor picked={shown} art={art} setArt={setArt} audience={audience} onAudience={setAudience} account={account} say={say} onBack={() => setStage("crop")} onNext={(at) => { movedAt.current = at; setStage("write"); }} /> : null}
        <header className={s.steps}>
          {step === "write" ? <button type="button" aria-label={story ? "꾸미기로 돌아가기" : "자르기로 돌아가기"} onClick={() => setStage(story ? "edit" : "crop")}><Glyph name={phone ? "back" : "arrow"} /></button>
            : step === "crop" || phone ? <button type="button" aria-label="올리지 않고 나가기" onClick={goBack}><Glyph name={phone ? "close" : "arrow"} /></button> : null}
          <h2>{step === "crop" ? "자르기" : `새 ${what} 만들기`}</h2>
          {step === "crop" ? <button key="next" type="button" onClick={(e) => { movedAt.current = e.timeStamp; setTool(null); setStage(story ? "edit" : "write"); }}>다음</button> : null}
          {step === "write" ? <button key="submit" type="submit" disabled={busy}>올리기</button> : null}
        </header>
        <div className={s.canvas} data-over={over || undefined} style={{ "--ratio": size } as React.CSSProperties}>
          {shown ? (
            <>
              <div className={s.cropBox}>
                {step === "crop" ? <Cropper picked={shown} ratio={size} zooming={tool === "zoom"} onChange={(next) => setPhotos(photos.map((it) => (it === shown ? next : it)))} /> : <div className={s.crop} data-still="">{story ? <StoryPreview picked={shown} art={art} /> : <Cut picked={shown} ratio={size} />}</div>}
                {story && say ? <p className={s.say2}>{say}</p> : null}
              </div>
              {at > 0 ? <button type="button" className={`${s.tool} ${s.left}`} data-tool="before" aria-label="이전 사진" onClick={() => setAt(at - 1)}><Icon name="left" size={16} /></button> : null}
              {at < photos.length - 1 ? <button type="button" className={s.tool} data-tool="next" aria-label="다음 사진" onClick={() => setAt(at + 1)}><Icon name="next" size={16} /></button> : null}
              {photos.length > 1 ? <span className={s.dots} aria-hidden="true">{photos.map((it, i) => <i key={it.url} data-on={i === at ? "" : undefined} />)}</span> : null}
              {step === "crop" ? (
                <>
                  {story ? null : toolButton("ratio", "사진 비율", "ratio")}
                  {toolButton("zoom", "사진 크기", "zoom")}
                  {toolButton("list", "고른 사진", "stack")}
                  {tool === "ratio" ? <div className={s.ratios} role="group" aria-label="사진 비율">{RATIOS.map((it) => <button key={it.value} type="button" aria-label={it.label} aria-pressed={it.value === ratio} onClick={() => setRatio(it.value)}>{it.short}<i style={{ aspectRatio: it.size }} /></button>)}</div> : null}
                  {tool === "list" ? (
                    <div className={s.picked}>
                      <ul className={s.thumbs} aria-label="고른 사진">
                        {/* eslint-disable-next-line @next/next/no-img-element -- 아직 올리지 않은 사진이다 */}
                        {photos.map((it, i) => <li key={it.url}><button type="button" aria-label={`${i + 1}번째 사진`} aria-pressed={i === at} onClick={() => setAt(i)}><img src={it.url} alt="" /></button>{i === at ? <button type="button" className={s.remove} aria-label="이 사진 빼기" onClick={remove}><Icon name="no" size={12} /></button> : null}</li>)}
                        {photos.length < MAX ? <li><button type="button" aria-label="사진 더 고르기" onClick={choose}><Icon name="plus" /></button></li> : null}
                      </ul>
                    </div>
                  ) : null}
                </>
              ) : null}
            </>
          ) : (
            <div className={s.empty}>
              <div className={s.where} role="group" aria-label="어디에 올릴까요?">
                <button type="button" aria-pressed={!story} onClick={() => setTo("feed")}>피드</button>
                <button type="button" aria-pressed={story} onClick={() => setTo("story")}>스토리</button>
              </div>
              <Glyph name="photos" size={96} />
              <b>{phone ? `사진을 ${MAX}장까지 고를 수 있어요` : "사진을 여기에 끌어다 놓으세요"}</b>
              <button type="button" disabled={busy} onClick={choose}>{phone ? "사진 고르기" : "컴퓨터에서 고르기"}</button>
            </div>
          )}
        </div>
        {step === "write" ? (
          <div className={s.fields}>
            <div className={s.writer}>
              <span className={s.face}>{account ? <OfficialLogo name={account.name} url={account.logoUrl} size={30} /> : <Avatar code={me.avatar} photo={me.photoUrl} size={19} />}</span>
              <b>{account?.name ?? me.name}</b>
              {accounts.length ? <button type="button" aria-haspopup="dialog" onClick={() => setNaming(true)}>바꾸기</button> : null}
            </div>
            {story ? <textarea key="story" className={s.edit} autoFocus={!phone} aria-label="한마디" placeholder="한마디 추가..." maxLength={100} value={say} onChange={(e) => setSay(e.target.value)} />
              : <textarea key="feed" className={s.edit} autoFocus={!phone} aria-label="글" placeholder="문구 추가..." maxLength={2000} value={text} onChange={(e) => setText(e.target.value)} />}
            <small className={s.length} aria-hidden="true">{story ? `${say.length}/100` : `${text.length.toLocaleString("ko-KR")}/2,000`}</small>
            {account ? <div className={o.open}><b>모두에게 보여요</b><p>공식 계정의 {story ? "스토리는" : "글은"} 모든 학생이 볼 수 있어요. 누가 올렸는지는 같은 단체의 운영자만 알 수 있고 다른 학생에게는 보이지 않아요.</p></div> : <AudiencePicker value={audience} onChange={setAudience} />}
            {story && account && art.items.some((it) => it.kind === "sticker" && it.type === "MENTION") ? <p className={s.note} role="status">단체 이름으로 올리면 언급은 빼고 올려요.</p> : null}
            <Link href={`${NEWS}/new`} replace className={s.toNews}><span>기간과 장소가 있는 행사예요?<small>학생 소식에 올리면 날짜에 맞춰 찾을 수 있어요. 바로 보이지 않고 확인한 뒤에 올라가요.</small></span><Icon name="next" size={20} /></Link>
            <p className={s.note}>{story ? `24시간 동안만 보여요.${photos.length > 1 ? " 지금 보이는 사진 한 장만 올려요." : ""} ` : ""}사진에 담긴 위치 정보는 지우고 올려요.</p>
          </div>
        ) : null}
        {naming ? <WriterSheet accounts={accounts} value={account} onChange={setPicked} title="누구 이름으로 올릴까요?" onClose={() => setNaming(false)} /> : null}
      </form>
      {dialog}
      <Dialog open={confirming} onClose={() => setConfirming(false)} title={`${account?.name} 이름으로 올릴까요?`} actions={<><Button onClick={() => setConfirming(false)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void sendAsAccount()}>올리기</Button></>}>모든 학생에게 {account?.name} {story ? "스토리로 보여요." : "글로 보이고, 알림을 켠 학생에게 알려요."} 내 이름은 다른 학생에게 보이지 않아요.</Dialog>
      <Dialog open={lost} onClose={() => setLost(false)} title={`${account?.name} 이름으로 올릴 수 없어요`} actions={<><Button onClick={() => setLost(false)}>닫기</Button><Button variant="danger" onClick={() => { setPicked(null); setLost(false); }}>내 이름으로 바꾸기</Button></>}>조금 전에 운영자에서 빠졌거나 계정이 멈췄어요. 적은 글과 사진은 그대로 있어요. 내 이름으로 바꾸면 이어서 올릴 수 있어요.</Dialog>
    </Overlay>
  );
}
