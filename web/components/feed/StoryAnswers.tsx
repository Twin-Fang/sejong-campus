"use client";

import { useRouter } from "next/navigation";
import { useCallback, useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { answerQuestion, answerSticker, ApiError, cancelReaction, getStickerAnswers, getStories, removeMention, type FeedMember, type Story, type StorySticker } from "@/lib/api";
import { ago, reasonOf } from "@/lib/community";
import { boxOf, hostOf, loadFace, lookOf, OPTION, optionsHeight, share, STICKER_NAME, TRACK, type StickerFace } from "@/lib/storySticker";
import { toast, toastError } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import s from "./feed.module.css";
import { Face, FeedMenu } from "./PostParts";
import { StickerPicture } from "./StoryAsk";

const FILL_MS = 400, STEP = 5;
const percent = (part: number, whole: number) => `${(part / whole) * 100}%`;

/** 실패하면 까닭을 띄우고 상태 코드를, 성공하면 0을 돌려준다 */
async function attempt(action: () => Promise<unknown>): Promise<number> {
  try {
    await action();
    return 0;
  } catch (err) {
    const status = err instanceof ApiError ? err.status : -1;
    toastError(status === 404 ? "지금은 답할 수 없는 스토리예요. 지웠거나 24시간이 지났어요." : reasonOf(err));
    return status;
  }
}

type Props = { story: Story; author: FeedMember; mine: boolean; /** 답한 뒤의 스티커. 없어졌으면 null이다 */ onChange: (id: string, next: StorySticker | null) => void; /** 적거나 끄는 동안 스토리를 멈춘다 */ onBusy: (busy: boolean) => void; onResults: () => void };

/** 스토리 사진 위의 스티커들. 사진이 틀보다 크면 잘린 만큼 함께 잘린다 */
export function StickerLayer(props: Props) {
  const { story, author } = props, [face, setFace] = useState<StickerFace>(null), asks = story.stickers.some((it) => it.type === "QUESTION");
  useEffect(() => { if (asks && !author.official) loadFace(author.avatar).then((image) => setFace({ image }), () => {}); }, [asks, author]);
  if (!story.stickers.length) return null;
  return <div className={s.stickers}><div>{story.stickers.map((it) => <Sticker key={it.id} {...props} sticker={it} face={author.official ? { letter: author.name[0] } : face} />)}</div></div>;
}

function Sticker({ story, mine, sticker, face, onChange, onBusy, onResults }: Props & { sticker: StorySticker; face: StickerFace }) {
  const router = useRouter(), { id, type, mention, options, result, myValue } = sticker, [w, h] = boxOf(sticker);
  const [open, setOpen] = useState(false), [sending, setSending] = useState(false), [value, setValue] = useState<number | null>(null), [text, setText] = useState("");
  const [filled, setFilled] = useState(1), [votes, setVotes] = useState(0);
  // 설문에 답할 때마다 비율이 차오른다
  useEffect(() => {
    if (!votes || matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    let from = 0, timer = requestAnimationFrame(function step(now) {
      from ||= now;
      const t = Math.min(1, (now - from) / FILL_MS);
      setFilled(1 - (1 - t) ** 3);
      if (t < 1) timer = requestAnimationFrame(step);
    });
    return () => { cancelAnimationFrame(timer); setFilled(1); };
  }, [votes]);

  const toggle = (next: boolean) => { setOpen(next); onBusy(next); };
  async function vote(value: number | null) {
    if (sending) return;
    setSending(true);
    const off = type === "REACTION" && sticker.answered;
    let next: StorySticker | undefined;
    const failed = await attempt(async () => { next = off ? await cancelReaction(story.id, id) : await answerSticker(story.id, id, value); });
    // 다른 기기에서 이미 답했으면 그 답을 받아 보인다
    if (failed === 409) next = (await getStories().catch(() => [])).flatMap((it) => it.stories).flatMap((it) => it.stickers).find((it) => it.id === id);
    if (next) onChange(id, next);
    if (!failed && type === "POLL") setVotes(votes + 1);
    setValue(null);
    setSending(false);
  }
  async function write() {
    setSending(true);
    if (!(await attempt(() => answerQuestion(story.id, id, text.trim())))) {
      onChange(id, { ...sticker, answered: true });
      setText("");
      toast("답을 보냈어요");
      toggle(false);
    }
    setSending(false);
  }
  async function leave() {
    setSending(true);
    if (!(await attempt(() => removeMention(story.id, id)))) { toggle(false); toast("내 이름을 뺐어요"); onChange(id, null); }
    else setSending(false);
  }

  /** 돌아간 막대 위에서 손가락이 있는 자리(0~100) */
  function valueAt(e: React.PointerEvent): number {
    const el = e.currentTarget.parentElement!, { left, top, width, height } = el.getBoundingClientRect(), turn = (sticker.rotation * Math.PI) / 180;
    const along = (e.clientX - left - width / 2) * Math.cos(turn) + (e.clientY - top - height / 2) * Math.sin(turn);
    return Math.round(Math.min(100, Math.max(0, (((along / el.offsetWidth + 0.5) * w - TRACK.from) / (TRACK.to - TRACK.from)) * 100)));
  }
  function drop() {
    onBusy(false);
    if (value !== null) void vote(value);
  }
  function slide(e: React.KeyboardEvent) {
    const now = value ?? 0, next = { ArrowRight: now + STEP, ArrowUp: now + STEP, ArrowLeft: now - STEP, ArrowDown: now - STEP, Home: 0, End: 100 }[e.key];
    if (next !== undefined) { onBusy(true); setValue(Math.min(100, Math.max(0, next))); }
    else if (e.key === "Enter" || e.key === " ") { onBusy(false); void vote(now); }
    else return;
    e.preventDefault();
  }

  // 마우스로 눌러도 스페이스로 멈출 수 있게 초점을 가져가지 않는다
  const keep = (e: React.MouseEvent) => e.preventDefault(), total = result?.count ?? 0, what = sticker.text || STICKER_NAME[type], average = result?.average ?? null;
  const whole = (label: string, onClick: () => void, more?: { pressed?: boolean; dialog?: boolean }) => <button type="button" className={s.stickerHit} aria-label={label} aria-pressed={more?.pressed} aria-haspopup={more?.dialog ? "dialog" : undefined} disabled={sending && type === "REACTION"} onMouseDown={keep} onClick={onClick} />;
  const summary = type === "POLL" ? options.map((it, i) => `${it} ${share(result?.optionCounts[i] ?? 0, total)}%`).join(", ") : type === "SLIDER" ? (average === null ? "아직 답이 없어요" : `평균 ${Math.round(average)}`) : `${total}개`;
  function hits() {
    if (type === "MENTION") return whole(`${mention!.name} 언급${mention!.me ? "" : ", 프로필 보기"}`, () => (mention!.me ? toggle(true) : router.push(`/members/${mention!.memberId}`)), { dialog: mention!.me });
    if (type === "LINK") return whole(`링크 ${sticker.text === hostOf(sticker.url!) ? "" : `${sticker.text}, `}${hostOf(sticker.url!)}`, () => toggle(true), { dialog: true });
    if (mine) return whole(`${what} 결과 보기, ${summary}`, onResults, { dialog: true });
    if (type === "QUESTION") return whole(`${what}, 답 적기`, () => toggle(true), { dialog: true });
    if (type === "REACTION") return whole(`${sticker.emoji} 공감 ${total}개`, () => void vote(null), { pressed: sticker.answered });
    if (type === "POLL") return <div role="group" aria-label={what}>{options.map((it, i) => <button key={i} type="button" className={s.stickerHit} aria-label={result ? `${it}, ${share(result.optionCounts[i], total)}%` : it} aria-pressed={myValue === i} onMouseDown={keep} onClick={() => { if (myValue !== i) void vote(i); }} style={{ inset: `${percent(h - optionsHeight(options.length) + OPTION.gap + i * OPTION.step, h)} ${percent(OPTION.gap, w)} auto`, height: percent(OPTION.height, h), borderRadius: 99 }} />)}</div>;
    if (sticker.answered) return <span className={s.stickerHit} role="img" aria-label={`${what}, 내 답 ${myValue}, 평균 ${Math.round(average ?? 0)}`} />;
    return <div className={s.stickerHit} data-slide="" role="slider" tabIndex={0} aria-label={`${what} ${sticker.emoji}. 화살표로 옮기고 Enter로 답해요`} aria-valuemin={0} aria-valuemax={100} aria-valuenow={value ?? 0} onKeyDown={slide} onBlur={() => { if (value !== null && !sending) { setValue(null); onBusy(false); } }}
      onPointerDown={(e) => { if (sending) return; e.currentTarget.setPointerCapture(e.pointerId); onBusy(true); setValue(valueAt(e)); }} onPointerMove={(e) => { if (e.currentTarget.hasPointerCapture(e.pointerId)) setValue(valueAt(e)); }} onPointerUp={drop} onPointerCancel={() => { setValue(null); onBusy(false); }} />;
  }
  return (
    <>
      <div data-sticker={type} style={{ left: `${sticker.x * 100}%`, top: `${sticker.y * 100}%`, width: `${sticker.width * 100}%`, height: `${sticker.height * 100}%`, rotate: `${sticker.rotation}deg` }}>
        <StickerPicture look={{ ...lookOf(sticker, face), value: value ?? undefined, filled }} w={w} h={h} density={Math.min(8, (sticker.width * 1620) / w)} />
        {hits()}
      </div>
      {open && type === "MENTION" ? (
        <Sheet title="이 스토리에서 나를 언급했어요" desc="내 이름을 빼면 이 스토리에서 다시 보이지 않아요." onClose={() => toggle(false)}>
          <button type="button" onClick={() => router.push(`/members/${mention!.memberId}`)}>내 프로필 보기</button>
          <button type="button" data-danger="" disabled={sending} onClick={() => void leave()}>내 이름 빼기</button>
        </Sheet>
      ) : null}
      {open && type === "LINK" ? (
        <Sheet title="이 주소로 갈까요?" desc="세종캠퍼스 밖의 사이트예요. 아는 주소인지 확인해 주세요." onClose={() => toggle(false)} form={<p className={s.address}>{sticker.url}</p>}
          action={<a className={`${ui.btn} ${ui.danger} ${s.openLink}`} href={sticker.url!} target="_blank" rel="noopener noreferrer nofollow" onClick={() => toggle(false)}>열기</a>} />
      ) : null}
      {open && type === "QUESTION" ? (
        <Sheet title={sticker.text || "질문에 답하기"} desc="스토리를 올린 사람에게 내 이름이 함께 보여요. 한 질문에 5번까지 답할 수 있어요." onClose={() => toggle(false)}
          form={<textarea className={s.answer} autoFocus aria-label="답" placeholder="답을 적어 주세요" maxLength={300} rows={3} value={text} onChange={(e) => setText(e.target.value)} />}
          action={<Button variant="danger" disabled={sending || !text.trim()} onClick={() => void write()}>보내기</Button>} />
      ) : null}
    </>
  );
}

/** 올린 사람이 보는 스티커 하나의 결과와 답한 사람. onGone은 답을 지우거나 그 학생을 차단했을 때 부른다 */
export function StickerResults({ storyId, sticker: { id, type, text, options, emoji }, onGone }: { storyId: string; sticker: StorySticker; onGone: () => void }) {
  const { value: answers, error, retry } = useLoad(useCallback(() => getStickerAnswers(storyId, id), [storyId, id]));
  const total = answers?.length ?? 0;
  return (
    <section className={s.result}>
      <h3 className={s.resultTitle}>{type === "REACTION" || type === "SLIDER" ? `${emoji} ` : ""}{text || STICKER_NAME[type]}{answers ? <small>{type === "QUESTION" ? `답 ${total}개` : `${total}명`}{type === "SLIDER" && total ? `, 평균 ${Math.round(answers.reduce((sum, it) => sum + it.value!, 0) / total)}` : ""}</small> : null}</h3>
      {type === "POLL" && answers ? <ul className={s.shares}>{options.map((it, i) => { const count = answers.filter((one) => one.value === i).length; return <li key={i}><i style={{ width: `${share(count, total)}%` }} /><span>{it}</span><b>{share(count, total)}%</b><small>{count}명</small></li>; })}</ul> : null}
      {error ? <SectionFailed message={`답을 불러오지 못했어요. ${error}`} onRetry={retry} />
        : !answers ? <p role="status">불러오고 있어요</p>
        : !total ? <p>답이 오면 여기에 모여요</p>
        : <ul className={s.viewerList}>{answers.map(({ id: answerId, member, value: chosen, content, createdAt }) => (
          <li key={answerId}><i><Face author={member} size={40} /></i>
            <span>{member.name}{type === "QUESTION" ? <em>{content}</em> : <small>{type === "POLL" ? options[chosen!] : type === "SLIDER" ? `${chosen}` : member.major}</small>}</span>
            <small>{ago(createdAt)}</small>
            {type === "QUESTION" ? <FeedMenu target={{ kind: "storyAnswers", id: answerId }} mine={false} anonymous={false} removable deleteDesc="답한 학생에게 알리지 않아요. 되돌릴 수 없어요." onGone={onGone} /> : null}
          </li>
        ))}</ul>}
    </section>
  );
}
