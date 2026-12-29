"use client";

import { useCallback, useState, type FormEvent } from "react";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import { QrCode } from "@/components/friend/QrCode";
import { Icon } from "@/components/Icon";
import { SectionFailed } from "@/components/state/AppStates";
import { TextField } from "@/components/TextField";
import { changeGameSetup, getChatRooms, joinGameRoom, type GameRoom, type ReportReason } from "@/lib/api";
import { attempt, REASONS } from "@/lib/community";
import { candidatesOf, firstNickname, isMoney, isUsable, keepNickname, MIN_CHOICES, MONEY_FOUND, NAME_LENGTH, outcomesFor, roomPath } from "@/lib/game";
import { toast, toastError } from "@/lib/toast";
import { useGameFoods } from "@/lib/useGameFoods";
import { useLoad } from "@/lib/useLoad";
import { FoodPicker, LadderEditor, LunchEditor, WheelEditor } from "./Editors";
import s from "./game.module.css";

type OpenRoom = Extract<GameRoom, { closed: false }>;

export const copyRoomLink = (id: string) => void navigator.clipboard.writeText(location.origin + roomPath(id)).then(() => toast("링크를 복사했어요"), () => toastError("링크를 복사하지 못했어요. 다시 시도해 주세요."));

/** QR, 코드, 링크. 휴대폰의 창과 넓은 화면의 옆자리가 같이 쓴다 */
export function InviteCard({ room }: { room: OpenRoom }) {
  return <div className={s.invite}><QrCode path={roomPath(room.id)} label="방으로 들어오는 QR" className={s.qr} /><div><p>방 코드</p><strong>{room.code}</strong><Button className={s.wide} onClick={() => copyRoomLink(room.id)}>링크 복사하기</Button></div></div>;
}
export function InviteSheet({ room, onShare, onClose }: { room: OpenRoom; onShare: () => void; onClose: () => void }) {
  return (
    <Sheet title="친구 부르기" desc="링크를 받은 사람은 로그인하지 않아도 구경할 수 있어요." onClose={onClose} form={<InviteCard room={room} />}>
      <button type="button" onClick={() => copyRoomLink(room.id)}><span className={s.act}><Icon name="link" />링크 복사하기</span></button>
      <button type="button" onClick={onShare}><span className={s.act}><Icon name="talk" />채팅방에 보내기</span></button>
    </Sheet>
  );
}

/** 방에서 쓸 이름을 적고 들어온다. 닫으면 구경한다 */
export function JoinSheet({ room, name, onJoined, onClose }: { room: OpenRoom; /** 로그인한 학생의 이름 */ name: string; onJoined: () => void; onClose: () => void }) {
  const [nickname, setNickname] = useState(() => firstNickname(name)), [busy, setBusy] = useState(false), bad = isMoney(nickname), ready = nickname.trim() !== "" && !bad && !busy;
  async function join(e?: FormEvent) {
    e?.preventDefault();
    if (!ready) return;
    setBusy(true);
    if (await attempt(() => joinGameRoom(room.id, nickname.trim()))) { keepNickname(nickname.trim()); onJoined(); } else setBusy(false);
  }
  return (
    <Sheet title="방에서 어떤 이름을 쓸까요?" desc="구경하는 사람에게도 이 이름이 보여요. 학번과 프로필은 보이지 않아요." onClose={onClose}
      form={<form onSubmit={(e) => void join(e)}><TextField label="방에서 쓸 이름" maxLength={NAME_LENGTH} autoComplete="off" value={nickname} onChange={(e) => setNickname(e.target.value)} />{bad ? <p className={s.hint} data-bad="" role="alert">{MONEY_FOUND}</p> : null}</form>}
      action={<Button variant="danger" className={s.done} disabled={!ready} onClick={() => void join()}>함께하기</Button>} />
  );
}

/** 방이나 결과를 남길 채팅방을 고른다. 퀴즈 방도 쓴다 */
export function ChatSheet({ result, send: share, onClose }: { /** 거짓이면 방을 보낸다 */ result: boolean; send: (to: { chatRoomId: string; clientMessageId: string }) => Promise<unknown>; onClose: () => void }) {
  const { value, error, retry } = useLoad(useCallback(() => getChatRooms(), [])), [busy, setBusy] = useState(false), [clientMessageId] = useState(() => crypto.randomUUID());
  const rooms = value?.content.filter((it) => !it.closed);
  async function send(chatRoomId: string) {
    setBusy(true);
    if (await attempt(() => share({ chatRoomId, clientMessageId }))) { onClose(); toast(result ? "채팅방에 결과를 남겼어요" : "채팅방에 보냈어요"); } else setBusy(false);
  }
  return (
    <Sheet title={`어느 채팅방에 ${result ? "남길까요" : "보낼까요"}?`} className={s.sheet} onClose={onClose}>
      {error ? <SectionFailed message={error} onRetry={retry} /> : !rooms ? <p className={s.hint} role="status">불러오고 있어요</p> : !rooms.length ? <p className={s.hint}>친구나 팀과 채팅을 시작하면 여기에서 고를 수 있어요.</p>
        : rooms.map((it) => <button key={it.id} type="button" disabled={busy} onClick={() => void send(it.id)}><span className={s.act}><Icon name="talk" /><span>{it.peer ?? it.title}<small>{it.memberCount}명</small></span></span></button>)}
    </Sheet>
  );
}

/** 신고하는 까닭을 고른다. 퀴즈 방도 쓴다 */
export function ReportSheet({ send, onClose }: { send: (reason: ReportReason) => Promise<unknown>; onClose: () => void }) {
  const [busy, setBusy] = useState(false);
  return (
    <Sheet title="왜 신고해요?" desc="누가 신고했는지는 다른 학생에게 알리지 않아요." onClose={onClose}>
      {REASONS.map((it) => <button key={it.value} type="button" disabled={busy} onClick={() => { setBusy(true); void attempt(() => send(it.value)).then((sent) => { if (sent) { onClose(); toast("신고했어요. 확인할게요."); } else setBusy(false); }); }}>{it.label}</button>)}
    </Sheet>
  );
}

/** 방장이 지금 게임에서 고를 것을 바꾼다. 저장하면 모두의 화면이 바뀐다 */
export function SetupSheet({ room, onSaved, onClose }: { room: OpenRoom; onSaved: () => void; onClose: () => void }) {
  const [draft, setDraft] = useState(() => ({ ...room.setup, ladder: { outcomes: outcomesFor(Math.max(room.participants.length, MIN_CHOICES), room.setup.ladder.outcomes) }, wheel: { people: false, items: room.setup.wheel.items.length ? room.setup.wheel.items : [{ name: "", weight: 1 }, { name: "", weight: 1 }] } }));
  const [open, setOpen] = useState(false), [busy, setBusy] = useState(false), { game } = room, menu = useGameFoods(draft.lunch.cafeteria, game === "LUNCH");
  const count = candidatesOf(menu.groups ?? [], draft.lunch).length, ready = game === "LUNCH" ? count >= MIN_CHOICES : isUsable(game === "WHEEL" ? draft.wheel.items.map((it) => it.name) : draft.ladder.outcomes);
  async function save() {
    setBusy(true);
    const setup = { ...room.setup, ...(game === "LUNCH" ? { lunch: draft.lunch } : game === "LADDER" ? { ladder: { outcomes: draft.ladder.outcomes.map((it) => it.trim()) } } : { wheel: { people: false, items: draft.wheel.items.map((it) => ({ ...it, name: it.name.trim() })) } }) };
    if (await attempt(() => changeGameSetup(room.id, game, setup))) { onSaved(); toast("고쳤어요"); } else setBusy(false);
  }
  return (
    <Sheet title={game === "LUNCH" ? "메뉴 고르기" : game === "WHEEL" ? "무엇을 돌릴까요?" : "어떤 결과를 넣을까요?"} className={s.sheet} onClose={onClose}
      form={game === "WHEEL" ? <WheelEditor items={draft.wheel.items} onChange={(items) => setDraft({ ...draft, wheel: { people: false, items } })} />
        : game === "LADDER" ? <LadderEditor outcomes={draft.ladder.outcomes} onChange={(_, outcomes) => setDraft({ ...draft, ladder: { outcomes } })} />
        : <><LunchEditor lunch={draft.lunch} menu={menu} opened={open} onOpen={() => setOpen(!open)} onChange={(lunch) => setDraft({ ...draft, lunch })} />{open ? <FoodPicker lunch={draft.lunch} menu={menu} onChange={(lunch) => setDraft({ ...draft, lunch })} /> : null}</>}
      action={<Button variant="danger" className={s.done} disabled={busy || !ready} onClick={() => void save()}>{game === "LUNCH" ? (ready ? "다 골랐어요" : "두 가지는 남겨 주세요") : "다 고쳤어요"}</Button>} />
  );
}
