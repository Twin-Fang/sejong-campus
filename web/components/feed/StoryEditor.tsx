"use client";

import { useEffect, useLayoutEffect, useRef, useState, type Dispatch, type SetStateAction } from "react";
import { Avatar } from "@/components/Avatar";
import { OfficialLogo } from "@/components/official/OfficialLogo";
import type { FeedAudience, MyOfficial, StickerType } from "@/lib/api";
import { PHOTO_TYPES, pick, type Picked } from "@/lib/crop";
import { useMe } from "@/lib/me";
import { ASK_ANYTHING, loadFace, PT, STICKER_LIMIT, STICKER_NAME, toLink } from "@/lib/storySticker";
import { compose, draw, HEIGHT, loadFont, shrink, sizeOf, STYLES, WIDTH, type Art, type Item, type StickerItem, type Stroke } from "@/lib/story";
import { toast, toastError } from "@/lib/toast";
import { Glyph } from "./Glyph";
import { AskEditor, LinkSheet, MentionSheet } from "./StoryAsk";
import { DragGuide, StoryBoard } from "./StoryBoard";
import { BRUSH, StoryDraw } from "./StoryDraw";
import { paint, StoryBackground, StoryFilter } from "./StoryPhoto";
import { FrameCaption, StickerSheet, type Pick } from "./StoryStickers";
import { layText, StoryText, type TextItem } from "./StoryText";
import { ColorPicker } from "./StoryTools";
import s from "./storyEditor.module.css";

type Mode = "text" | "stickers" | "frame" | "ask" | "draw" | "filter" | "background";
/** 글자를 쓰는 자리의 위와 아래에 남기는 높이(px). 위는 단추, 아래는 고르는 줄과 도구 막대다 */
const ABOVE = 78, BELOW = 60;
/** 글자 도구 막대가 판 아래로 나온 높이(px) */
const BAR = 34.5;
/** 도구를 닫으면 초점이 돌아갈 단추 */
const HOME: Record<Mode, string> = { text: "text", stickers: "sticker", frame: "sticker", ask: "sticker", draw: "draw", filter: "filter", background: "more" };
/** 얹는 사진의 긴 변 */
const STICKER_EDGE = 1280;
/** 새로 얹는 것과 프레임을 쓰는 자리의 높이 */
const MIDDLE = 985;

/** 답하는 스티커를 만드는 자리의 위(pt). 앱의 기준표에서 잰 값이다 */
const ASK_TOP: Record<StickerType, number> = { MENTION: 231.5, LINK: 231.5, POLL: 135.5, QUESTION: 267, SLIDER: 324.5, REACTION: 314.5 };

/** 자판 위로 보이는 자리의 위와 높이. iPhone의 자판은 화면을 줄이지 않고 덮으면서 화면을 밀어 올린다 */
function useVisible(): { top: number; height: number } {
  const [visible, setVisible] = useState({ top: 0, height: Infinity });
  useEffect(() => {
    const view = window.visualViewport;
    if (!view) return;
    const look = () => setVisible({ top: Math.round(view.offsetTop), height: Math.round(view.height) });
    look();
    view.addEventListener("resize", look);
    view.addEventListener("scroll", look);
    return () => { view.removeEventListener("resize", look); view.removeEventListener("scroll", look); };
  }, []);
  return visible;
}

/** 꾸민 것을 그대로 보인다 */
export function StoryPreview({ picked, art }: { picked: Picked; art: Art }) {
  const ref = useRef<HTMLCanvasElement>(null);
  useLayoutEffect(() => { draw(ref.current!.getContext("2d")!, picked, art); }, [picked, art]);
  return <canvas ref={ref} width={WIDTH} height={HEIGHT} role="img" aria-label="꾸민 사진" className={s.preview} />;
}

/** 스토리 꾸미기. 화면은 올릴 사진과 같은 canvas이고, 그 위에 누를 자리와 도구를 놓는다 */
export function StoryEditor({ picked, art, setArt, audience, onAudience, account, say, onBack, onNext }: { picked: Picked; art: Art; setArt: Dispatch<SetStateAction<Art>>; audience: FeedAudience; onAudience: (audience: FeedAudience) => void; account: MyOfficial | null; say: string; onBack: () => void; onNext: (at: number) => void }) {
  const root = useRef<HTMLDivElement>(null), board = useRef<HTMLDivElement>(null), canvas = useRef<HTMLCanvasElement>(null), typing = useRef<HTMLDivElement>(null), shown = useRef<Item | null>(null);
  const input = useRef<HTMLInputElement>(null), photoKind = useRef<"photo" | "frame">("photo");
  const [mode, setMode] = useState<Mode | null>(null), [draft, setDraft] = useState<Item | null>(null);
  const [scale, setScale] = useState(0), [, setFonts] = useState(0), [open, setOpen] = useState(false), [menu, setMenu] = useState(false), [busy, setBusy] = useState(false), [picking, setPicking] = useState(false);
  const [drag, setDrag] = useState<{ id: string; over: boolean } | null>(null);
  const [brush, setBrush] = useState(BRUSH), [live, setLive] = useState<Stroke | null>(null);
  const visible = useVisible(), me = useMe(), covered = Math.max(0, HEIGHT * scale + BAR - visible.height);

  const asking = draft?.kind === "sticker" ? draft : null;

  useLayoutEffect(() => {
    const el = board.current!, watcher = new ResizeObserver(() => setScale(el.clientWidth / WIDTH));
    setScale(el.clientWidth / WIDTH);
    watcher.observe(el);
    return () => watcher.disconnect();
  }, []);
  // 시각, 날짜, 프레임도 기본 글꼴로 쓴다
  useEffect(() => { loadFont("basic").then(() => setFonts((n) => n + 1), () => {}); }, []);
  // 글꼴을 받으면 다시 그린다. 받지 못하면 기기의 글꼴로 보인다
  const font = draft?.kind === "text" ? draft.font : null;
  useEffect(() => {
    if (font) loadFont(font).then(() => setFonts((n) => n + 1), () => toastError("글꼴을 불러오지 못했어요. 인터넷 연결을 확인하고 다시 골라 주세요."));
  }, [font]);

  /** 쓰는 글자의 줄과 자리를 맞춘다 */
  function laid(): Item | null {
    if (draft?.kind !== "text" || !typing.current || !scale) return draft;
    const bottom = HEIGHT * scale - covered;
    return layText(typing.current, draft, scale, { top: ABOVE / scale, height: Math.max(120, bottom - ABOVE - BELOW) / scale });
  }
  // 그릴 것이 바뀔 때만 화면이 바뀌므로 바뀔 때마다 모두 다시 그린다
  useLayoutEffect(() => {
    shown.current = laid();
    const items = drag?.over ? art.items.map((it) => (it.id === drag.id ? { ...it, scale: it.scale * 0.35 } : it)) : asking ? art.items.filter((it) => it.id !== asking.id) : art.items;
    draw(canvas.current!.getContext("2d")!, picked, { ...art, items }, { draft: picking || asking ? null : shown.current, live });
  });

  function close() {
    const home = mode && HOME[mode];
    setMode(null);
    setDraft(null);
    if (home) requestAnimationFrame(() => root.current?.querySelector<HTMLElement>(`[data-tool="${home}"]`)?.focus({ preventScroll: true }));
  }
  const put = (item: Item) => setArt((it) => (it.items.some((one) => one.id === item.id) ? { ...it, items: it.items.map((one) => (one.id === item.id ? item : one)) } : { ...it, items: [...it.items, item] }));
  function write(item?: TextItem) {
    setDraft(item ?? { id: crypto.randomUUID(), x: WIDTH / 2, y: MIDDLE, scale: 1, angle: 0, kind: "text", text: "", lines: [], font: "basic", size: 88, color: "#ffffff", box: 0, align: "center" });
    setMode("text");
  }
  /** 색을 고르는 동안 도구가 감춰져도 Esc가 듣게 초점을 판에 둔다 */
  function startPicking() {
    setPicking(true);
    root.current?.focus();
  }
  function stopPicking() {
    setPicking(false);
    typing.current?.querySelector("textarea")?.focus();
  }
  /** 사진에서 고른 색을 지금 쓰는 도구에 넣는다 */
  function pickColor(color: string) {
    stopPicking();
    if (draft?.kind === "text") setDraft({ ...draft, color });
    else if (mode === "background") setArt((it) => ({ ...it, ...paint(it, color) }));
    else setBrush({ ...brush, color });
  }
  /** 고른 스티커를 가운데에 얹는다 */
  async function stick(picked: Pick) {
    const base = { id: crypto.randomUUID(), x: WIDTH / 2, y: MIDDLE, scale: 1, angle: 0 };
    if (picked.kind === "photo" || picked.kind === "frame") {
      photoKind.current = picked.kind;
      return input.current?.click();
    }
    if (picked.kind === "sticker") return (await ask(picked.type)) && close();
    if (picked.kind === "emoji") put({ ...base, ...picked });
    else if (picked.kind === "character") {
      const image = new Image();
      image.src = `/story/characters/${picked.code}.webp`;
      try {
        await image.decode();
      } catch {
        return toastError("캐릭터를 불러오지 못했어요. 다시 골라 주세요.");
      }
      put({ ...base, ...picked, image });
    } else put({ ...base, kind: picked.kind, at: new Date(), style: 0 });
    close();
  }
  /** 답하는 스티커를 만든다. 하나씩만 얹는 것이 이미 있으면 그것을 고친다. 고칠 것 없이 바로 놓았으면 true다 */
  async function ask(type: StickerType): Promise<boolean> {
    const placed = art.items.filter((it): it is StickerItem => it.kind === "sticker" && it.type === type), limit = STICKER_LIMIT[type];
    if (placed.length >= limit) {
      if (limit === 1) tap(placed[0], true);
      else toastError(`${STICKER_NAME[type]}${type === "LINK" ? "는" : "은"} ${limit}개까지 얹을 수 있어요.`);
      return false;
    }
    const face = type !== "QUESTION" ? null : account ? { letter: account.name[0] } : await loadFace(me.avatar, me.photoUrl).catch(() => null);
    const item: StickerItem = { id: crypto.randomUUID(), x: WIDTH / 2, y: 0, scale: 1, angle: 0, kind: "sticker", type, style: 0, text: type === "QUESTION" ? ASK_ANYTHING : "", options: type === "POLL" ? ["예", "아니요"] : [], emoji: type === "REACTION" || type === "SLIDER" ? "😍" : "", url: "", name: "", memberId: null, face };
    // 질문은 적힌 글로 바로 놓고, 누르면 고친다
    if (type === "QUESTION") { put(settle(item)); return true; }
    setMenu(false);
    setDraft(item);
    setMode("ask");
    return false;
  }
  /** 고친 것은 있던 자리에, 새것은 만들던 자리에 놓는다. 여러 개면 조금씩 아래에 놓는다 */
  function settle(item: StickerItem): StickerItem {
    const from = art.items.find((it) => it.id === item.id);
    if (from) return { ...item, x: from.x, y: from.y, scale: Math.min(from.scale, HEIGHT / sizeOf(item)[1]), angle: from.angle };
    const same = art.items.filter((it) => it.kind === "sticker" && ASK_TOP[it.type] === ASK_TOP[item.type]).length;
    return { ...item, y: (ASK_TOP[item.type] + same * 44) * PT + sizeOf(item)[1] / 2 };
  }
  /** 비운 것은 처음의 글로 채우거나 뺀다 */
  function doneAsking(item: StickerItem) {
    if (item.type === "LINK") {
      const url = toLink(item.url);
      if (!url) return;
      put(settle({ ...item, url, text: item.text.trim() }));
    } else if (item.type === "MENTION") {
      if (item.memberId) put(settle(item));
    } else {
      const options = item.options.map((it, i) => it.trim() || (item.type === "POLL" && ["예", "아니요"][i]) || "").filter(Boolean);
      put(settle({ ...item, options, text: item.text.trim() || (item.type === "QUESTION" ? ASK_ANYTHING : "") }));
    }
    close();
  }
  async function addPhoto(file: File | undefined) {
    if (!file) return;
    const found = PHOTO_TYPES.includes(file.type) ? await pick(file).catch(() => null) : null;
    if (!found) return toastError("JPG, PNG, WebP 사진을 골라 주세요.");
    const image = shrink(found.image, STICKER_EDGE), base = { id: crypto.randomUUID(), x: WIDTH / 2, y: MIDDLE, scale: 1, angle: 0 };
    URL.revokeObjectURL(found.url);
    if (photoKind.current === "photo") {
      put({ ...base, kind: "photo", image, style: 0 });
      return close();
    }
    setDraft({ ...base, kind: "frame", image, caption: "", at: new Date(file.lastModified) });
    setMode("frame");
  }
  /** 쓴 글자를 얹는다. 비었으면 지운다. 고친 것은 있던 자리로 돌아간다 */
  async function done() {
    if (asking) return doneAsking(asking);
    if (draft?.kind === "frame") {
      const from = art.items.find((it) => it.id === draft.id);
      put(from ? { ...draft, x: from.x, y: from.y, scale: from.scale, angle: from.angle } : draft);
    }
    if (draft?.kind !== "text") return close();
    await loadFont(draft.font).catch(() => {});
    const item = laid() as TextItem, from = art.items.find((it) => it.id === item.id);
    while (item.lines.length && !item.lines[item.lines.length - 1].trim()) item.lines.pop();
    if (!item.lines.length) setArt((it) => ({ ...it, items: it.items.filter((one) => one.id !== item.id) }));
    else put(from ? { ...item, x: from.x, y: from.y, scale: from.scale, angle: from.angle } : item);
    close();
  }
  function tap(item: Item | null, force = false) {
    if (mode && !force) return;
    if (menu) return setMenu(false);
    if (!item) return write();
    if (item.kind === "text") return write(item);
    if (item.kind === "sticker") {
      setDraft(item);
      return setMode("ask");
    }
    if (item.kind === "frame") {
      setDraft({ ...item, x: WIDTH / 2, y: MIDDLE, scale: 1, angle: 0 });
      return setMode("frame");
    }
    // 누를 때마다 모양이 바뀐다
    if ("style" in item) put({ ...item, style: (item.style + 1) % STYLES });
  }
  async function save() {
    setMenu(false);
    setBusy(true);
    try {
      const file = new File([await compose(picked, art, true)], "story.jpg", { type: "image/jpeg" });
      // 휴대폰은 공유 창에서 사진 앱에 저장한다
      if (matchMedia("(pointer: coarse)").matches && navigator.canShare?.({ files: [file] })) await navigator.share({ files: [file] });
      else {
        const url = URL.createObjectURL(file);
        Object.assign(document.createElement("a"), { href: url, download: file.name }).click();
        setTimeout(() => URL.revokeObjectURL(url), 1000);
        toast("사진을 저장했어요");
      }
    } catch (err) {
      if ((err as Error).name !== "AbortError") toastError("사진을 저장하지 못했어요. 다시 시도해 주세요.");
    }
    setBusy(false);
  }
  /** Esc는 쓰던 도구만 닫는다. 도구가 없으면 창이 나갈지 묻는다 */
  function key(e: React.KeyboardEvent) {
    if (e.key !== "Escape" || e.nativeEvent.isComposing || (!mode && !menu)) return;
    e.preventDefault();
    e.stopPropagation();
    if (menu) setMenu(false);
    else if (picking) stopPicking();
    else if (asking && (asking.type === "LINK" || asking.type === "MENTION")) close();
    else void done();
  }
  const face = (size: number) => (account ? <OfficialLogo name={account.name} url={account.logoUrl} size={size} /> : <Avatar code={me.avatar} photo={me.photoUrl} size={size} />);
  const tool = (name: string, label: string, node: React.ReactNode, onClick: () => void, expanded?: boolean) => <li key={name}><span aria-hidden="true">{label}</span><button type="button" className={s.round} data-tool={name} aria-label={label} aria-expanded={expanded} onClick={onClick}>{node}</button></li>;
  const idle = !mode && !drag;
  return (
    <div ref={root} className={s.editor} style={visible.top ? { transform: `translateY(${visible.top}px)` } : undefined} tabIndex={-1} onKeyDown={key}>
      <h2 className={s.title}>스토리 꾸미기</h2>
      <div ref={board} className={s.board} data-picking={picking || undefined}>
        <StoryBoard art={art} setArt={setArt} scale={scale} canvas={canvas} still={!!mode && mode !== "background"} movable={mode === "background"} onTap={tap} onDrag={setDrag}>
          {drag ? <DragGuide name={account?.name ?? "내 스토리"} face={<i>{face(26)}</i>} say={say} over={drag.over} /> : null}
        </StoryBoard>
        {idle ? (
          <>
            <button type="button" className={`${s.round} ${s.exit}`} aria-label="자르기로 돌아가기" onClick={onBack}><Glyph name="back" size={20} /></button>
            <ul className={s.tools} data-open={open || undefined}>
              {tool("text", "글자", <b aria-hidden="true">Aa</b>, () => write())}
              {tool("sticker", "스티커", <Glyph name="sticker" />, () => { setMenu(false); setMode("stickers"); })}
              {tool("filter", "필터", <Glyph name="sparkle" />, () => { setMenu(false); setMode("filter"); })}
              {tool("draw", "그리기", <Glyph name="scribble" />, () => { setMenu(false); setMode("draw"); })}
              {open && !account ? tool("mention", "언급", <Glyph name="at" />, () => void ask("MENTION")) : null}
              {open ? tool("more", "더 보기", <Glyph name="more" />, () => setMenu(!menu), menu) : null}
              <li><button type="button" className={s.fold} aria-label={open ? "도구 접기" : "도구 더 보기"} aria-expanded={open} onClick={() => { setOpen(!open); setMenu(false); }}><Glyph name={open ? "up" : "down"} size={16} /></button></li>
            </ul>
            {menu ? (
              <div className={s.menu} style={{ "--at": account ? 4 : 5 } as React.CSSProperties}>
                <button type="button" disabled={busy} onClick={() => void save()}><Glyph name="download" />저장하기</button>
                <button type="button" onClick={() => { setMenu(false); setMode("background"); }}><Glyph name="fill" />배경색</button>
              </div>
            ) : null}
          </>
        ) : null}
        {picking ? <ColorPicker canvas={canvas} onPick={pickColor} /> : null}
        {mode === "draw" ? <StoryDraw brush={brush} onBrush={setBrush} scale={scale} live={live} onLive={setLive} onStroke={(stroke) => setArt((it) => ({ ...it, strokes: [...it.strokes, stroke] }))} canUndo={art.strokes.length > 0} onUndo={() => setArt((it) => ({ ...it, strokes: it.strokes.slice(0, -1) }))} onDone={close} onDropper={startPicking} /> : null}
        {mode === "filter" ? <StoryFilter image={picked.image} value={art.filter} onChange={(filter) => setArt((it) => ({ ...it, filter }))} onDone={close} /> : null}
        {mode === "background" ? <StoryBackground art={art} onChange={(next) => setArt((it) => ({ ...it, ...next }))} onDone={close} onDropper={startPicking} /> : null}
        {mode === "frame" && draft?.kind === "frame" ? (
          <>
            <FrameCaption root={typing} draft={draft} scale={scale} onChange={setDraft} onDone={() => void done()} />
            <button type="button" className={s.act} data-side="left" onClick={close}>닫기</button>
            <button type="button" className={s.act} data-side="right" onClick={() => void done()}>완료</button>
          </>
        ) : null}
        {asking && asking.type !== "LINK" && asking.type !== "MENTION" ? <AskEditor draft={asking} px={(scale * WIDTH) / 393} top={ASK_TOP[asking.type]} covered={covered - BAR} avatar={me.avatar} photo={me.photoUrl} onChange={setDraft} onDone={() => void done()} /> : null}
        {asking?.type === "LINK" ? <LinkSheet draft={asking} onChange={setDraft} onDone={() => void done()} onClose={close} /> : null}
        {mode === "text" && draft?.kind === "text" ? (
          <>
            <StoryText root={typing} draft={draft} scale={scale} covered={covered} onChange={setDraft} onDropper={startPicking} />
            <button type="button" className={s.act} data-side="right" onClick={() => void done()}>완료</button>
          </>
        ) : null}
      </div>
      <input ref={input} type="file" hidden accept={PHOTO_TYPES.join()} aria-label="얹을 사진" onChange={(e) => { const file = e.target.files?.[0]; e.target.value = ""; void addPhoto(file); }} />
      {asking?.type === "MENTION" ? <MentionSheet draft={asking} taken={art.items.flatMap((it) => (it.kind === "sticker" && it.memberId && it.id !== asking.id ? [it.memberId] : []))} onChange={setDraft} onDone={() => void done()} onClose={close} /> : null}
      {mode === "stickers" ? <StickerSheet official={!!account} onPick={(it) => void stick(it)} onClose={close} /> : null}
      {idle ? (
        <div className={s.after}>
          {account ? <button type="button" aria-pressed="true"><i>{face(26)}</i><b>{account.name}</b></button> : (
            <>
              <button type="button" aria-pressed={audience === "ALL"} onClick={() => onAudience("ALL")}><i>{face(me.photoUrl ? 26 : 18)}</i><b>모두에게</b></button>
              <button type="button" aria-pressed={audience === "FRIENDS"} onClick={() => onAudience("FRIENDS")}><i data-only=""><svg viewBox="0 0 24 24" width="16" height="16" fill="currentColor" aria-hidden="true"><path d="m12 3 2.7 5.8 6.3.8-4.6 4.3 1.2 6.2L12 17.1l-5.6 3 1.2-6.2L3 9.6l6.3-.8Z" /></svg></i><b>친구에게만</b></button>
            </>
          )}
          <button type="button" className={s.go} aria-label="다음" onClick={(e) => onNext(e.timeStamp)}><Glyph name="arrow" size={22} /></button>
        </div>
      ) : null}
    </div>
  );
}
