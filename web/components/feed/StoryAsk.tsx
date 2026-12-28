"use client";

import { useEffect, useLayoutEffect, useRef, useState, type CSSProperties } from "react";
import { Avatar } from "@/components/Avatar";
import { Icon } from "@/components/Icon";
import { Skeleton } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getFriends, type AvatarCode } from "@/lib/api";
import { drawSticker, sizeOf, type Item, type StickerItem } from "@/lib/story";
import { CARDS, DISCS, pickStyle, PT, STICKER_NAME, stylesOf, toLink, type StickerLook } from "@/lib/storySticker";
import { useLoad } from "@/lib/useLoad";
import { Glyph } from "./Glyph";
import { Face } from "./PostParts";
import { EMOJIS } from "./StoryStickers";
import s from "./storyEditor.module.css";

/** 스티커의 그림. 만드는 화면과 보는 화면이 같이 쓴다. w, h는 그릴 칸(pt)이고 density는 1pt에 쓰는 픽셀이다 */
export function StickerPicture({ look, w, h, density = 3, className }: { look: StickerLook; w: number; h: number; density?: number; className?: string }) {
  const ref = useRef<HTMLCanvasElement>(null), width = Math.ceil(w * density), height = Math.ceil(h * density);
  useLayoutEffect(() => {
    const ctx = ref.current!.getContext("2d")!;
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.clearRect(0, 0, width, height);
    ctx.setTransform(width / w, 0, 0, height / h, width / 2, height / 2);
    drawSticker(ctx, look, w, h);
  });
  return <canvas ref={ref} className={className} width={width} height={height} aria-hidden="true" />;
}

type Edit = { draft: StickerItem; onChange: (draft: Item) => void; onDone: () => void };
const nextStyle = (draft: StickerItem): StickerItem => ({ ...draft, style: (draft.style + 1) % stylesOf(draft.type) });
const StyleButton = ({ draft, onChange }: Pick<Edit, "draft" | "onChange">) => <button type="button" className={s.recolor} aria-label={`색 바꾸기, 지금은 ${stylesOf(draft.type)}가지 중 ${draft.style + 1}번째`} onMouseDown={(e) => e.preventDefault()} onClick={() => onChange(nextStyle(draft))}><i className={s.wheel} /></button>;

const SLIDES = ["😍", "😂", "😀", "🔥", "😡", "😱", "😢", "🙌", "❤️", "👏", "🎉", "💯", "🥹", "🤔", "😴", "📚"], REACTIONS = ["😍", "😂", "😮", "😢"];

/** 줄이 늘면 따라 커지는 물음 칸 */
function Title({ value, label, onChange, onDone }: { value: string; label: string; onChange: (text: string) => void; onDone: () => void }) {
  return <label className={s.askTitle} data-value={value || label}><textarea autoFocus aria-label={label} placeholder={label} maxLength={100} rows={1} value={value} onFocus={(e) => e.target.setSelectionRange(value.length, value.length)} onChange={(e) => onChange(e.target.value.replace(/\n/g, " "))} onKeyDown={(e) => { if (e.key === "Enter" && !e.nativeEvent.isComposing) { e.preventDefault(); onDone(); } }} /></label>;
}

/** 설문, 질문, 이모지 막대, 공감을 만들고 고친다. 카드의 치수는 그리는 것과 같고, iPhone이 화면을 키우지 않게 1.2배로 만들어 줄여 보인다 */
export function AskEditor({ draft, px, top, covered, avatar, photo, onChange, onDone }: Edit & { /** 1pt가 화면에서 몇 px인지 */ px: number; top: number; /** 자판이 판을 가린 높이(px) */ covered: number; avatar: AvatarCode; photo: string | null }) {
  const card = useRef<HTMLDivElement>(null), [all, setAll] = useState(false), [lift, setLift] = useState(0), [page, setPage] = useState(0);
  const { type, options, emoji } = draft, color = pickStyle(CARDS, draft.style), set = (next: Partial<StickerLook>) => onChange({ ...draft, ...next });
  const picks = type === "SLIDER" || type === "REACTION", field = type === "QUESTION" && !draft.style ? "#e0e0e0" : color.field;
  // 자판에 가리면 가린 만큼 올린다
  useLayoutEffect(() => {
    const height = (card.current?.offsetHeight ?? 0) * (px / 1.2), room = card.current!.parentElement!.offsetHeight - Math.max(0, covered) - (picks ? 56 : 8);
    setLift(Math.min(Math.max(0, top * px + height - room), Math.max(0, top * px - 48)));
  }, [px, top, covered, picks, draft]);
  const style = { top: top * px - lift, "--shrink": px / 1.2, "--head": color.head, "--head-text": color.headText, "--body": color.body, "--ink": color.text, "--field": field, "--hint": type === "QUESTION" && !draft.style ? "#5e5e5e" : color.hint } as CSSProperties;
  const row = type === "SLIDER" ? [SLIDES.slice(0, 8), SLIDES.slice(8)] : [REACTIONS];
  return (
    <div className={s.ask} onPointerDown={(e) => { if (e.target === e.currentTarget) onDone(); }}>
      {type === "REACTION" ? <><p className={s.askNote} style={{ top: 166 * px }}>공감 스티커</p><p className={s.askHint} style={{ top: 281 * px }}>누르면 모양이 바뀌어요</p></> : <StyleButton draft={draft} onChange={onChange} />}
      <button type="button" className={s.act} data-side="right" onClick={onDone}>완료</button>
      <div ref={card} className={s.card} data-type={type} style={style} role="group" aria-label={`${STICKER_NAME[type]} 스티커`}>
        {type === "POLL" ? (
          <>
            <div className={s.askHead}><Title value={draft.text} label="질문 쓰기..." onChange={(text) => set({ text })} onDone={onDone} /></div>
            {(options.length < 4 ? [...options, ""] : options).map((option, i) => <input key={i} data-new={i === options.length ? "" : undefined} aria-label={i === options.length ? "보기 더하기" : `보기 ${i + 1}`} placeholder={i < 2 ? ["예", "아니요"][i] : "보기 더하기..."} maxLength={30} autoComplete="off" value={option} onChange={(e) => set({ options: options.toSpliced(i, 1, e.target.value) })} onBlur={() => { if (i > 1 && i < options.length && !option.trim()) set({ options: options.toSpliced(i, 1) }); }} onKeyDown={(e) => { if (e.key === "Enter" && !e.nativeEvent.isComposing) { e.preventDefault(); onDone(); } }} />)}
          </>
        ) : type === "QUESTION" ? (
          <>
            <i className={s.askFace}>{draft.face && "letter" in draft.face ? <b>{draft.face.letter}</b> : <Avatar code={avatar} photo={photo} size={33.6} />}</i>
            <Title value={draft.text} label="질문 쓰기..." onChange={(text) => set({ text })} onDone={onDone} />
            <p className={s.askField}>답을 적어 주세요</p>
          </>
        ) : type === "SLIDER" ? (
          <>
            <Title value={draft.text} label="질문 쓰기..." onChange={(text) => set({ text })} onDone={onDone} />
            <p className={s.askTrack} aria-hidden="true"><i>{emoji}</i></p>
          </>
        ) : <button type="button" className={s.disc} data-bare={pickStyle(DISCS, draft.style) ? undefined : ""} style={{ background: pickStyle(DISCS, draft.style) ?? "none" }} aria-label={`${emoji} 모양 바꾸기, 지금은 ${DISCS.length}가지 중 ${draft.style + 1}번째`} onClick={() => onChange(nextStyle(draft))}>{emoji}</button>}
      </div>
      {type === "QUESTION" ? <p className={s.askHint} style={{ bottom: Math.max(16, covered + 12) }}>답은 스토리를 올린 사람만 볼 수 있어요</p> : null}
      {picks ? (
        <div className={s.askEmojis} data-type={type} style={covered > 0 ? { bottom: covered + 4 } : undefined} role="group" aria-label="이모지" onMouseDown={(e) => e.preventDefault()} onScroll={(e) => setPage(Math.round((e.target as HTMLElement).scrollLeft / (e.target as HTMLElement).clientWidth))}>
          <div>{row.map((list, i) => <div key={i}>{list.map((it) => <button key={it} type="button" aria-pressed={it === emoji} onClick={() => set({ emoji: it })}>{it}</button>)}{type === "REACTION" ? <button type="button" data-more="" aria-label="이모지 더 보기" aria-expanded={all} onClick={() => setAll(true)}><Glyph name="plus" size={20} /></button> : null}</div>)}</div>
          {row.length > 1 ? <span className={s.pageDots} aria-hidden="true">{row.map((_, i) => <i key={i} data-on={i === page ? "" : undefined} />)}</span> : null}
        </div>
      ) : null}
      {all ? <div className={s.allEmojis} role="group" aria-label="모든 이모지"><div className={s.emojis}>{EMOJIS.map((it) => <button key={it} type="button" onClick={() => { set({ emoji: it }); setAll(false); }}>{it}</button>)}</div></div> : null}
    </div>
  );
}

/** 만드는 동안 보이는 알약 스티커 */
function PillPreview({ draft }: { draft: StickerItem }) {
  const [w, h] = sizeOf(draft).map((it) => it / PT);
  return <span style={{ width: w, height: h }}><StickerPicture look={draft} w={w} h={h} className={s.fill} /></span>;
}

/** 언급할 친구를 고른다 */
export function MentionSheet({ draft, taken, onChange, onDone, onClose }: Edit & { /** 이미 언급한 친구 */ taken: string[]; onClose: () => void }) {
  const { value, error, retry } = useLoad(getFriends), [query, setQuery] = useState("");
  const friends = value?.filter((it) => it.relation === "FRIEND"), shown = friends?.filter((it) => it.name.toLowerCase().includes(query.trim().toLowerCase()));
  return (
    <div className={s.sheetOver} data-dim="" role="dialog" aria-label="친구 언급하기" onClick={(e) => { if (e.target === e.currentTarget) onClose(); }}>
      <button type="button" className={s.act} data-side="left" onClick={onClose}>닫기</button>
      {draft.memberId ? <StyleButton draft={draft} onChange={onChange} /> : null}
      <button type="button" className={s.act} data-side="right" disabled={!draft.memberId} onClick={onDone}>완료</button>
      <div className={s.pillPreview} aria-live="polite">{draft.memberId ? <PillPreview draft={draft} /> : <p>언급할 친구를 골라 주세요</p>}</div>
      <div className={s.people}>
        <label className={s.find}><Icon name="search" size={16} /><input type="search" autoFocus aria-label="친구 찾기" placeholder="이름으로 찾기" value={query} onChange={(e) => setQuery(e.target.value)} /></label>
        {error ? <SectionFailed message={`친구를 불러오지 못했어요. ${error}`} onRetry={retry} />
          : !shown ? <ul aria-busy="true">{[0, 1, 2, 3].map((i) => <li key={i}><span><Skeleton w="60px" h="60px" radius="full" /><Skeleton w="6em" /></span></li>)}</ul>
          : !friends!.length ? <p>친구를 추가하면 여기에서 언급할 수 있어요.</p>
          : !shown.length ? <p>이름을 다시 확인해 주세요.</p>
          : <ul>{shown.map((it) => <li key={it.memberId}><button type="button" aria-pressed={draft.memberId === it.memberId} disabled={taken.includes(it.memberId)} onClick={() => onChange({ ...draft, memberId: it.memberId, name: it.name })}><Face author={it} size={60} /><span>{it.name}<small>{taken.includes(it.memberId) ? "이미 언급했어요" : it.major}</small></span><i>{draft.memberId === it.memberId ? <Glyph name="check" size={14} /> : null}</i></button></li>)}</ul>}
      </div>
    </div>
  );
}

/** 링크의 주소와 보일 글을 적는다 */
export function LinkSheet({ draft, onChange, onDone, onClose }: Edit & { onClose: () => void }) {
  const [naming, setNaming] = useState(!!draft.text), url = toLink(draft.url), wrong = draft.url.trim() !== "" && !url, [tried, setTried] = useState(false), input = useRef<HTMLInputElement>(null);
  useEffect(() => input.current?.focus({ preventScroll: true }), []);
  const submit = () => { if (url) onDone(); else setTried(true); }, bad = tried && (wrong || !url);
  return (
    <div className={s.linkSheet} role="dialog" aria-label="링크 추가">
      <header><button type="button" aria-label="닫기" onClick={onClose}><Glyph name="close" size={20} /></button><h3>링크 추가</h3><button type="button" aria-label="완료" data-ready={url ? "" : undefined} onClick={submit}><Glyph name="check" size={22} /></button></header>
      <label>주소<input ref={input} type="url" inputMode="url" enterKeyHint="done" autoComplete="off" autoCapitalize="none" placeholder="https://example.com" maxLength={500} aria-invalid={bad} aria-describedby="link-note" value={draft.url} onChange={(e) => onChange({ ...draft, url: e.target.value })} onKeyDown={(e) => { if (e.key === "Enter" && !e.nativeEvent.isComposing) { e.preventDefault(); submit(); } }} /></label>
      <p id="link-note" role={bad ? "alert" : undefined} data-bad={bad || undefined}>{bad ? "https://로 시작하는 주소를 적어 주세요." : "스토리를 보는 사람이 스티커를 누르면 이 주소로 갈 수 있어요."}</p>
      {naming ? <label>스티커에 보일 글<input autoComplete="off" autoFocus={!draft.text} placeholder="예: 신청하러 가기" maxLength={100} value={draft.text} onChange={(e) => onChange({ ...draft, text: e.target.value })} onKeyDown={(e) => { if (e.key === "Enter" && !e.nativeEvent.isComposing) { e.preventDefault(); submit(); } }} /></label>
        : <button type="button" className={s.linkName} onClick={() => setNaming(true)}><Glyph name="plus" size={20} />스티커에 보일 글 바꾸기</button>}
      {url ? <div className={s.linkPreview}><PillPreview draft={{ ...draft, url }} /><StyleButton draft={draft} onChange={onChange} /></div> : null}
    </div>
  );
}
