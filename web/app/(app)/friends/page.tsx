"use client";

import { useMediaQuery } from "@mantine/hooks";
import { useRouter } from "next/navigation";
import { useState, type FormEvent } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import chat from "@/components/chat/chat.module.css";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { MyQr } from "@/components/friend/MyQr";
import { PersonRow } from "@/components/friend/PersonRow";
import s from "@/components/friend/friend.module.css";
import { Icon } from "@/components/Icon";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { acceptFriend, blockFriend, getFriendRequests, getFriends, openFriendChat, removeFriend, requestFriend, searchFriends, setSearchable, type Friend } from "@/lib/api";
import { CHAT } from "@/lib/chat";
import { attempt } from "@/lib/community";
import { useMe, useSetMe } from "@/lib/me";
import { toast, type ToastKind } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

const load = () => Promise.all([getFriends(), getFriendRequests()]).then(([friends, requests]) => ({ friends, ...requests }));

/** 찾은 학생의 버튼. 이미 친구이거나 요청했으면 그렇다고 적는다 */
function FoundAction({ person: { memberId, name, relation }, busy, run }: { person: Friend; busy: boolean; run: Run }) {
  if (relation === "NONE") return <Button variant="danger" disabled={busy} onClick={() => void run(() => requestFriend(memberId), `${name} 님에게 친구 요청을 보냈어요`)}>친구 신청하기</Button>;
  if (relation === "RECEIVED") return <Button variant="danger" disabled={busy} onClick={() => void run(() => acceptFriend(memberId), `${name} 님과 친구가 됐어요`)}>받기</Button>;
  return <Button disabled>{relation === "FRIEND" ? "친구예요" : "신청했어요"}</Button>;
}

type Run = (action: () => Promise<unknown>, done?: string, kind?: ToastKind) => Promise<boolean>;

export default function FriendsPage() {
  const me = useMe(), setMe = useSetMe(), router = useRouter(), wide = useMediaQuery("(min-width: 761px)", false, { getInitialValueInEffect: false });
  const { value, error, retry } = useLoad(load), [last, setLast] = useState(value);
  const [keyword, setKeyword] = useState(""), [found, setFound] = useState<{ keyword: string; people: Friend[] } | null>(null);
  const [busy, setBusy] = useState(false), [picked, setPicked] = useState<Friend | null>(null), [blocking, setBlocking] = useState(false), [qr, setQr] = useState(false);
  // 다시 받는 동안 앞의 목록을 그대로 보인다
  if (value && value !== last) setLast(value);
  const shown = value ?? last;
  if (error && !shown) return <LoadFailed title="친구를 불러오지 못했어요" desc={error} />;
  const search = async (asked: string) => setFound({ keyword: asked, people: await searchFriends(asked) });
  const run: Run = async (action, done, kind) => {
    setBusy(true);
    const ok = await attempt(action);
    if (ok) {
      setPicked(null);
      if (done) toast(done, kind);
      retry();
    }
    setBusy(false);
    return ok;
  };
  // 찾은 결과의 상태는 다시 찾지 않고 서버가 돌려준 값으로 바꾼다. 찾는 횟수에 한도가 있다
  const runFound: Run = (action, done) => run(async () => {
    const next = await action() as Friend;
    setFound((now) => now && { ...now, people: now.people.map((it) => (it.memberId === next.memberId ? next : it)) });
  }, done);
  async function submit(e: FormEvent) {
    e.preventDefault();
    const asked = keyword.trim();
    if (!asked || busy) return;
    setBusy(true);
    await attempt(() => search(asked));
    setBusy(false);
  }
  const talk = (person: Friend) => run(async () => router.push(`${CHAT}/${(await openFriendChat(person.memberId)).id}`));
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} home={CHAT} />
      <h1>친구</h1>
      <div className={s.cols}>
        <div>
          <section className={s.part}>
            <h2>친구 찾기</h2>
            <form className={s.find} role="search" onSubmit={(e) => void submit(e)}>
              <input type="search" aria-label="학번이나 이름" placeholder="학번이나 이름을 끝까지 적어 주세요" autoComplete="off" maxLength={100} value={keyword} onChange={(e) => setKeyword(e.target.value)} />
              <Button type="submit" variant="danger" disabled={busy || !keyword.trim()}>찾기</Button>
            </form>
            {found ? found.people.length ? <ul aria-label="찾은 학생">{found.people.map((it) => <li key={it.memberId}><PersonRow person={it}><FoundAction person={it} busy={busy} run={runFound} /></PersonRow></li>)}</ul>
              : <p className={s.note} role="status">‘{found.keyword}’ 학생을 찾지 못했어요. 학번이나 이름을 끝까지 적었는지 확인하거나 QR로 추가해 보세요.</p> : null}
            {wide ? null : <p className={s.note}><Button onClick={() => setQr(true)}>내 QR 보여 주기</Button></p>}
          </section>
          {!shown ? <Waiting><section className={s.part}><h2>친구</h2>{THREE.map((i) => <div key={i} className={s.person}><Skeleton w="48px" h="48px" radius="16" /><span><strong><Skeleton w="30%" /></strong><small><Skeleton w="50%" /></small></span></div>)}</section></Waiting> : (
            <>
              {shown.received.length ? (
                <section className={s.part}>
                  <h2>받은 요청 {shown.received.length}</h2>
                  <ul>{shown.received.map((it) => <li key={it.memberId}><PersonRow person={it}><span className={s.acts}>
                    <Button disabled={busy} onClick={() => void run(() => removeFriend(it.memberId), "요청을 거절했어요", "undone")}>거절하기</Button>
                    <Button variant="danger" disabled={busy} onClick={() => void run(() => acceptFriend(it.memberId), `${it.name} 님과 친구가 됐어요`)}>받기</Button>
                  </span></PersonRow></li>)}</ul>
                </section>
              ) : null}
              {shown.sent.length ? (
                <section className={s.part}>
                  <h2>보낸 요청 {shown.sent.length}</h2>
                  <ul>{shown.sent.map((it) => <li key={it.memberId}><PersonRow person={it}><Button disabled={busy} onClick={() => void run(() => removeFriend(it.memberId), "요청을 취소했어요", "undone")}>요청 취소하기</Button></PersonRow></li>)}</ul>
                </section>
              ) : null}
              <section className={s.part}>
                <h2>친구{shown.friends.length ? ` ${shown.friends.length}` : ""}</h2>
                {shown.friends.length ? (
                  <ul>{shown.friends.map((it) => <li key={it.memberId}><PersonRow person={it} linked><span className={s.acts}>
                    <button type="button" className={c.iconButton} disabled={busy} aria-label={`${it.name} 님과 대화하기`} onClick={() => void talk(it)}><Icon name="talk" /></button>
                    <button type="button" className={c.iconButton} aria-label={`${it.name} 님 더 보기`} onClick={() => { setBlocking(false); setPicked(it); }}><Icon name="more" size={22} /></button>
                  </span></PersonRow></li>)}</ul>
                ) : <p className={s.note}>첫 친구를 만나 보세요. QR을 보여 주거나 이름으로 찾으면 연락처를 몰라도 대화할 수 있어요.</p>}
              </section>
            </>
          )}
          <section className={s.part}>
            <button type="button" className={s.setting} role="switch" aria-checked={me.searchable} disabled={busy} onClick={() => void run(async () => setMe(await setSearchable(!me.searchable)))}>
              <span>다른 학생이 나를 찾게 하기<small>꺼도 QR로는 친구가 될 수 있어요</small></span><i className={chat.switch} aria-hidden="true" />
            </button>
          </section>
        </div>
        {wide ? <aside className={s.side} aria-label="내 QR"><MyQr /><p>친구가 휴대폰으로 QR을 찍거나 링크를 눌러 확인하면 바로 친구가 돼요.</p></aside> : null}
      </div>
      {qr ? <Sheet title="내 QR" desc="친구가 QR을 찍거나 링크를 눌러 확인하면 바로 친구가 돼요." onClose={() => { setQr(false); retry(); }} form={<MyQr />} /> : null}
      {picked && !blocking ? (
        <Sheet key="menu" title={`${picked.name} 님`} onClose={() => setPicked(null)}>
          <button type="button" disabled={busy} onClick={() => void run(() => removeFriend(picked.memberId), "친구를 끊었어요", "undone")}>친구 끊기</button>
          <button type="button" onClick={() => setBlocking(true)}>차단하기</button>
        </Sheet>
      ) : null}
      {picked && blocking ? (
        <Sheet key="block" title="이 학생을 차단할까요?" desc={`친구가 끊기고 ${picked.name} 님의 글과 메시지가 보이지 않아요. 내 정보에서 언제든 풀 수 있어요.`} onClose={() => setPicked(null)}
          action={<Button variant="danger" disabled={busy} onClick={() => void run(() => blockFriend(picked.memberId), "차단했어요", "undone")}>차단하기</Button>} />
      ) : null}
    </div>
  );
}
