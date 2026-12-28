"use client";

/* eslint-disable @next/next/no-img-element -- 작은 SVG라 Next 이미지 서버를 거치지 않는다 */
import { useCallback, useLayoutEffect, useRef } from "react";
import { Sheet } from "@/components/community/Sheet";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getChatReactors, REACTIONS, type ChatMessage, type ChatReactionType, type ChatRoom } from "@/lib/api";
import { shortName } from "@/lib/chat";
import { useLoad } from "@/lib/useLoad";
import { ChatFace } from "./ChatFace";
import s from "./chat.module.css";

const lookOf = (type: ChatReactionType) => REACTIONS.find((it) => it.type === type)!;
export const ReactionIcon = ({ type, size, alt = "" }: { type: ChatReactionType; size: number; alt?: string }) => <img src={lookOf(type).icon} alt={alt} width={size} height={size} />;

/** 메시지 메뉴의 공감 줄. 내가 한 것을 다시 고르면 취소한다 */
export function ReactionPicker({ mine, onPick }: { mine: ChatReactionType | null; onPick: (type: ChatReactionType | null) => void }) {
  return (
    <div role="group" aria-label="공감" className={s.picker}>
      {REACTIONS.map(({ type, name }) => <button key={type} type="button" role="menuitemradio" aria-checked={type === mine} aria-label={`${name} 공감`} onClick={() => onPick(type === mine ? null : type)}><span><ReactionIcon type={type} size={24} /></span></button>)}
    </div>
  );
}

/** 말풍선 아래에 달린 공감. 누르면 같은 공감을 하거나 취소한다. onReact가 없는 방에서는 내 공감을 취소하는 것만 된다. 길게 누르거나 오른쪽을 누르는 것은 메시지 줄이 받는다 */
export function Reactions({ message: { reactions, myReaction }, canReact, onReact, onGrow }: { message: ChatMessage; canReact: boolean; onReact: (type: ChatReactionType | null) => void; /** 공감이 달리거나 없어져 높이가 바뀌었다 */ onGrow: (line: Element, by: number) => void }) {
  const box = useRef<HTMLDivElement>(null), line = useRef<Element | null>(null), height = useRef<number | null>(null);
  useLayoutEffect(() => {
    const now = box.current ? box.current.offsetHeight + parseFloat(getComputedStyle(box.current).marginTop) : 0, was = height.current;
    line.current = box.current?.closest("[data-id]") ?? line.current;
    height.current = now;
    if (was !== null && was !== now && line.current) onGrow(line.current, now - was);
  });
  if (!reactions.length) return null;
  return (
    <div ref={box} className={s.reactions} data-reactions="">
      {reactions.map(({ type, count }) => {
        const mine = type === myReaction, able = mine || canReact;
        return (
          <button key={type} type="button" className={s.reaction} data-on={mine ? "" : undefined} aria-disabled={!able} aria-label={`${lookOf(type).name} ${count}명${mine ? ", 내가 공감함" : ""}`}
            onClick={(e) => { if (!able) return; if (mine && count === 1) e.currentTarget.closest<HTMLElement>("[data-id]")?.focus({ preventScroll: true }); onReact(mine ? null : type); }}>
            <ReactionIcon type={type} size={16} />{count}
          </button>
        );
      })}
    </div>
  );
}

/** 공감한 사람. 먼저 한 사람부터 보인다. 열어 둔 동안 공감이 바뀌면 다시 받는다 */
export function ReactorSheet({ message: { id, reactions }, room, onClose }: { message: ChatMessage; room: ChatRoom; onClose: () => void }) {
  // eslint-disable-next-line react-hooks/exhaustive-deps -- 공감이 바뀔 때마다 다시 받는다
  const { value, error, retry } = useLoad(useCallback(() => getChatReactors(room.id, id), [room.id, id, reactions]));
  return (
    <Sheet title="공감한 사람" onClose={onClose} form={
      error ? <SectionFailed message="누가 공감했는지 불러오지 못했어요" onRetry={retry} />
        : !value ? <Waiting><p className={s.reactor}><Skeleton h="36px" /></p></Waiting>
          : <ul className={s.reactors}>{value.map((it) => <li key={it.participantId} className={s.reactor}><ChatFace code={it.avatar} photo={it.photoUrl} size={36} /><span>{it.participantId === room.myParticipantId ? "나" : shortName(room.kind, it.name)}</span><ReactionIcon type={it.type} size={24} alt={lookOf(it.type).name} /></li>)}</ul>
    } />
  );
}
