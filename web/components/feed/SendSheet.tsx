"use client";

import Link from "next/link";
import { useRef, useState } from "react";
import { Face } from "@/components/Face";
import { Icon } from "@/components/Icon";
import { Skeleton } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { getChatRooms, getFriends, shareFeed, type AvatarCode, type CommunityTarget } from "@/lib/api";
import { shortName } from "@/lib/chat";
import { attempt } from "@/lib/community";
import { copyLink, share } from "@/lib/share";
import { toast, toastError } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import s from "./feed.module.css";
import { Glyph } from "./Glyph";
import { Overlay } from "./Overlay";

const MAX_PLACES = 10, MAX_LENGTH = 1000, DRAG_PX = 60;
/** 보낼 곳. 채팅방이거나, 아직 나눈 이야기가 없는 친구다 */
type Place = { id: string; room: boolean; name: string; group: boolean; faces: { code: AvatarCode; photo: string | null }[] };

/** 최근에 이야기한 방부터, 그다음 방이 없는 친구 */
async function loadPlaces(): Promise<Place[]> {
  const [{ content }, friends] = await Promise.all([getChatRooms(), getFriends()]), rooms = content.filter((it) => !it.closed);
  const talked = new Set(rooms.filter((it) => it.kind === "FRIEND_DIRECT").map((it) => it.peerMemberId));
  return [
    ...rooms.map(({ id, kind, title, peer, peerAvatar, peerPhotoUrl, avatars, photoUrls }) => ({ id, room: true, group: peer === null, name: peer === null ? title : shortName(kind, peer), faces: peerAvatar ? [{ code: peerAvatar, photo: peerPhotoUrl }] : avatars.map((code, i) => ({ code, photo: photoUrls[i] })) })),
    ...friends.filter((it) => it.relation === "FRIEND" && !talked.has(it.memberId)).map(({ memberId, name, avatar, photoUrl }) => ({ id: memberId, room: false, group: false, name, faces: [{ code: avatar, photo: photoUrl }] })),
  ];
}

/** 피드의 글이나 스토리를 채팅으로 보내는 창. 휴대폰에서는 아래에서 올라온다. path는 링크로 보낼 주소다 */
export function SendSheet({ target, path, friendsOnly, onClose }: { target: CommunityTarget; path: string; /** 친구에게만 보이는 것 */ friendsOnly: boolean; onClose: () => void }) {
  const { value: places, error, retry } = useLoad(loadPlaces), [query, setQuery] = useState(""), [text, setText] = useState("");
  const [picked, setPicked] = useState<string[]>([]), [sent, setSent] = useState<string[]>([]), [failed, setFailed] = useState<Record<string, string>>({}), [busy, setBusy] = useState(false);
  // 보냈는지 모른 채 다시 보내도 한 번만 남게 같은 번호를 쓴다
  const [messageId] = useState(() => crypto.randomUUID()), [tall, setTall] = useState(false), dragged = useRef(0);
  const what = target.kind === "stories" ? "스토리예요" : "글이에요", url = () => location.origin + path;
  const shown = places?.filter((it) => it.name.toLowerCase().includes(query.trim().toLowerCase()));

  function toggle(id: string) {
    if (picked.includes(id)) setPicked(picked.filter((it) => it !== id));
    else if (picked.length < MAX_PLACES) setPicked([...picked, id]);
    else toastError(`한 번에 ${MAX_PLACES}곳까지 보낼 수 있어요.`);
  }
  async function send() {
    if (busy) return;
    setBusy(true);
    const chosen = places!.filter((it) => picked.includes(it.id)), ids = (room: boolean) => chosen.filter((it) => it.room === room).map((it) => it.id);
    await attempt(async () => {
      const { results } = await shareFeed(target, { clientMessageId: messageId, roomIds: ids(true), friendIds: ids(false), content: text.trim() });
      const idOf = (it: (typeof results)[number]) => (it.roomId ?? it.friendId)!, missed = results.filter((it) => !it.sent);
      if (!missed.length) {
        toast(chosen.length === 1 ? `${chosen[0].name}${chosen[0].group ? "에" : " 님에게"} 보냈어요` : `${chosen.length}곳에 보냈어요`);
        return onClose();
      }
      setSent([...sent, ...results.filter((it) => it.sent).map(idOf)]);
      setFailed(Object.fromEntries(missed.map((it) => [idOf(it), it.message ?? "잠시 뒤 다시 시도해 주세요."])));
      setPicked(missed.map(idOf));
    });
    setBusy(false);
  }
  const missed = places?.filter((it) => failed[it.id] && picked.includes(it.id)) ?? [];
  return (
    <Overlay label="보내기" className={s.send} onClose={onClose}>
      <div className={s.sendBox} data-tall={tall ? "" : undefined}>
        <div className={s.grip} aria-hidden="true" onPointerDown={(e) => { e.currentTarget.setPointerCapture(e.pointerId); dragged.current = e.clientY; }} onPointerUp={(e) => { const moved = e.clientY - dragged.current; if (moved < -DRAG_PX) setTall(true); else if (moved > DRAG_PX) { if (tall) setTall(false); else onClose(); } }} />
        <h2>보내기</h2>
        <button type="button" className={s.sendClose} aria-label="닫기" onClick={onClose}><Glyph name="close" /></button>
        <label className={s.sendFind}><Icon name="search" size={16} /><input type="search" aria-label="받을 사람 찾기" placeholder="이름으로 찾기" value={query} onChange={(e) => setQuery(e.target.value)} /></label>
        {friendsOnly ? <p className={s.sendNote}>친구에게만 보이는 {what}. 볼 수 없는 사람에게는 내용이 보이지 않아요.</p> : null}
        <div className={s.places}>
          {error ? <SectionFailed message={`보낼 곳을 불러오지 못했어요. ${error}`} onRetry={retry} />
            : !shown ? <ul aria-busy="true">{[0, 1, 2, 3, 4, 5].map((i) => <li key={i}><span><Skeleton w="74px" h="74px" radius="full" /><Skeleton w="4em" /></span></li>)}</ul>
            : !places!.length ? <p>친구를 추가하면 여기에서 바로 보낼 수 있어요.<Link href="/friends" className={`${ui.btn} ${ui.link}`}>친구 추가하기</Link></p>
            : !shown.length ? <p>이름을 다시 확인해 주세요.</p>
            : <ul>{shown.map(({ id, name, group, faces }) => (
              <li key={id}><button type="button" aria-pressed={picked.includes(id)} disabled={busy || sent.includes(id)} onClick={() => toggle(id)}>
                <span className={s.placeFace} data-pair={faces.length > 1 ? "" : undefined}>{(faces.length ? faces.slice(0, 2) : [null]).map((it, i) => <span key={i} className={s.face}><Face code={it?.code ?? null} photo={it?.photo} size={faces.length > 1 ? 38 : 50} icon={group ? "people" : "person"} /></span>)}{picked.includes(id) ? <i><Glyph name="check" size={12} /></i> : null}</span>
                <span className={s.placeName}>{name}</span>{sent.includes(id) ? <small>보냈어요</small> : null}
              </button></li>
            ))}</ul>}
        </div>
        {picked.length ? (
          <form className={s.sendWrite} onSubmit={(e) => { e.preventDefault(); void send(); }}>
            {missed.length ? <div role="alert"><b>보내지 못한 곳이 있어요</b>{missed.map((it) => <p key={it.id}>{it.name} · {failed[it.id]}</p>)}</div> : null}
            <input aria-label="함께 보낼 메시지" placeholder="메시지 쓰기..." maxLength={MAX_LENGTH} autoComplete="off" value={text} onChange={(e) => setText(e.target.value)} />
            <button type="submit" disabled={busy}>{missed.length ? "다시 보내기" : picked.length > 1 ? `${picked.length}곳에 보내기` : "보내기"}</button>
          </form>
        ) : (
          <div className={s.sendMore}>
            <button type="button" onClick={() => void copyLink(url())}><span><Icon name="link" size={28} /></span>링크 복사</button>
            {typeof navigator !== "undefined" && "share" in navigator ? <button type="button" onClick={() => void share(url(), "지금은 보내지 못했어요. 링크를 복사해 주세요.")}><span><Glyph name="share" /></span>다른 앱으로 보내기</button> : null}
          </div>
        )}
      </div>
    </Overlay>
  );
}
