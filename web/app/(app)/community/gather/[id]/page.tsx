"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useEffect, useState, type ReactNode } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import { ContentMenu } from "@/components/community/ContentMenu";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import { ApplyForm } from "@/components/gather/ApplyForm";
import { FareNote, Shares } from "@/components/gather/Fare";
import { Removed, Roles, shortName, Team } from "@/components/gather/People";
import s from "@/components/gather/gather.module.css";
import { Icon } from "@/components/Icon";
import t from "@/components/market/trade.module.css";
import { FactsSkeleton, Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import ui from "@/components/ui.module.css";
import { ApiError, closeGathering, deleteGathering, getGathering, joinGathering, leaveGathering, openGatherChat, removeGatherMember, restoreGatherMember, type GatherDetail, type GatherMember, type GatherRemoved } from "@/lib/api";
import { CHAT } from "@/lib/chat";
import { attempt, didAgo, reasonOf } from "@/lib/community";
import { GATHER, hasMet, isFull, isOver, kindOf, seatsText, shareOf, stateOf, timeOf } from "@/lib/gather";
import { won } from "@/lib/market";
import { MEETS } from "@/lib/meet";
import { toast } from "@/lib/toast";
import { clock, whenLabel } from "@/lib/when";

type Ask = "leave" | "close";

export default function GatheringPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), router = useRouter();
  const [detail, setDetail] = useState<GatherDetail | null>(null), [error, setError] = useState<unknown>(null);
  const [busy, setBusy] = useState(false), [ask, setAsk] = useState<Ask | null>(null), [applying, setApplying] = useState(false), [removing, setRemoving] = useState<GatherMember | null>(null), [restoring, setRestoring] = useState<GatherRemoved | null>(null);
  useEffect(() => {
    let alive = true;
    getGathering(id).then((it) => { if (alive) setDetail(it); }, (err) => { if (alive) setError(err); });
    return () => { alive = false; };
  }, [id]);
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title="글을 찾지 못했어요" />;
  if (error) return <LoadFailed title="글을 불러오지 못했어요" desc={reasonOf(error)} />;
  if (!detail) return <DetailSkeleton />;
  const { item, content, application, removedMembers } = detail, { type, mine, joined, applied, approval, fare, participantCount, applicantCount } = item;
  const kind = kindOf(type), state = stateOf(item), taxi = type === "TAXI", met = hasMet(item), inside = mine || joined, together = inside && participantCount > 1, again = approval ? "지원" : "참여";
  // 모집 마감이 지나도 글쓴이가 마치기 전에는 고를 수 있다
  const choosing = mine && approval && !item.finished && !met && !isFull(item);

  /** 바꾼 뒤에는 글을 다시 받는다. 그사이 자리가 차서 실패했을 때도 지금 상태를 보여 준다 */
  async function run(action: () => Promise<unknown>, done: string) {
    setBusy(true);
    const ok = await attempt(action);
    if (ok) toast(done);
    await attempt(async () => setDetail(await getGathering(id)));
    setBusy(false);
    return ok;
  }
  async function join(body: { roleId?: string; message?: string }) {
    if (await run(() => joinGathering(id, body), approval ? "지원했어요. 글쓴이가 고르면 알려 드려요." : "함께하게 됐어요")) setApplying(false);
  }
  async function toRoom(href: (roomId: string) => string) {
    setBusy(true);
    if (!await attempt(async () => router.push(href((await openGatherChat(id)).id)))) setBusy(false);
  }
  if (applying && !item.closed && !joined && !applied && !item.removed) return <ApplyForm item={item} busy={busy} onBack={() => setApplying(false)} onSubmit={(body) => void join(body)} />;

  const main = (label: string, onClick: () => void) => <Button variant="main" disabled={busy} onClick={onClick}>{label}</Button>;
  const link = (label: string, onClick: () => void) => <Button variant="link" disabled={busy} onClick={onClick}>{label}</Button>;
  const chat = <Button variant="main" disabled={busy} onClick={() => void toRoom((roomId) => `${CHAT}/${roomId}`)}>채팅방 가기</Button>;
  const others = <Link href={`${GATHER}?type=${type}`} className={`${ui.btn} ${t.neutral}`}>다른 글 보기</Link>;

  /** 아래의 주 버튼과 그 위의 안내 */
  function dock(): { note?: string; acts: ReactNode } | null {
    if (mine) {
      const pick = choosing && applicantCount ? <Link href={`${GATHER}/${id}/pick`} className={`${ui.btn} ${ui.main}`}>지원한 학생 {applicantCount}명 보기</Link> : null;
      const close = !item.finished && !met && !isFull(item) ? link("모집 마치기", () => setAsk("close")) : null;
      if (!pick && !together && !close) return null;
      return { note: pick ? undefined : together ? undefined : approval ? "지원한 학생이 생기면 알려 드려요." : "함께할 학생이 들어오면 알려 드려요.", acts: <>{pick}{together ? pick ? <Button className={t.neutral} disabled={busy} onClick={() => void toRoom((roomId) => `${CHAT}/${roomId}`)}>채팅방 가기</Button> : chat : null}{close}</> };
    }
    if (joined) return { acts: <>{chat}{met ? null : link("참여 취소하기", () => setAsk("leave"))}</> };
    if (applied) return { note: item.finished || isFull(item) ? "글쓴이가 다른 학생과 함께하기로 했어요." : "글쓴이가 고르면 알려 드려요.", acts: <Button className={t.neutral} disabled={busy} onClick={() => setAsk("leave")}>지원 취소하기</Button> };
    if (item.removed) return { note: `글쓴이가 내보내서 이 글에는 다시 ${again}할 수 없어요.`, acts: others };
    if (item.closed) return { note: `${state.label}. 지금은 다른 글을 둘러보세요.`, acts: others };
    if (approval) return { note: "글쓴이가 고르면 단체 채팅방에 들어가요.", acts: main("지원하기", () => setApplying(true)) };
    return { note: "참여하면 단체 채팅방에 들어가요.", acts: main(taxi ? "같이 타기" : "참여하기", () => { if (item.roles.length) setApplying(true); else void join({}); }) };
  }
  const bottom = dock(), role = application && item.roles.find((it) => it.id === application.roleId);
  const facts: [string, ReactNode][] = [
    ...(kind.meeting ? [] : [["언제까지", timeOf(item)]] as [string, ReactNode][]),
    ...(!kind.meeting && item.place ? [["모이는 때와 곳", item.place]] as [string, ReactNode][] : []),
    ...(type === "COURSE" ? [["과목", `${item.courseName} ${item.section}분반${item.sectionOnly ? "에게만 보여요" : ""}`]] as [string, ReactNode][] : []),
    ...(approval && !mine && !applied && !item.removed ? [["지원", applicantCount ? `${applicantCount}명이 해보겠다고 했어요` : "첫 번째로 지원해 보세요"]] as [string, ReactNode][] : []),
    ["올린 학생", <span key="author">{mine ? "나" : item.author}<small>{didAgo(item.createdAt, "올렸어요")}</small></span>],
  ];
  const nowPeople = Math.max(inside || item.closed ? participantCount : participantCount + 1, 2);
  return (
    <div className={`${t.detail} ${s.detail}`}>
      <BackLink className={`${c.back} hit`} label="같이 하기" home={GATHER} />
      <article>
        <div className={s.main}>
          <div className={t.stateLine}>
            <em className={ui.state} data-on={state.on ? "" : undefined}>{kind.label} · {state.label}</em>
            <span className={t.menu}><ContentMenu target={{ kind: "posts", id }} mine={mine} anonymous={false} onEdit={met ? undefined : () => router.push(`${GATHER}/${id}/edit`)} onGone={() => router.replace(GATHER)} onDelete={() => deleteGathering(id)} deleteDesc="참여한 기록도 함께 지워요. 채팅방은 남아요. 되돌릴 수 없어요." /></span>
          </div>
          {taxi ? <h1 className={s.route}><span><small>출발</small>{item.departure}</span><span><small>도착</small>{item.destination}</span></h1> : <h1>{item.title}</h1>}
          {kind.meeting ? <div className={t.when}><p><Icon name="clock" />{whenLabel(item.deadline)}</p><p><Icon name="pin" />{item.place}</p></div> : null}
          {content ? <p className={s.words}>{content}</p> : null}
          <dl className={t.facts}>{facts.map(([name, value]) => <div key={name}><dt>{name}</dt><dd>{value}</dd></div>)}</dl>
          {type === "MEAL" ? <p className={s.tip}>먹은 만큼 각자 내요. {clock(item.deadline)}이 지나면 모집을 마쳐요.</p> : null}
        </div>
        <aside className={s.aside}>
          {application ? <section><h2>내가 보낸 지원</h2><dl className={t.facts}>{role ? <div><dt>역할</dt><dd>{role.name}</dd></div> : null}<div><dt>한마디</dt><dd className={s.message}>{application.message}</dd></div></dl></section> : null}
          <section>
            <h2>{together && (item.closed || approval) ? `${participantCount}명이 ${taxi && met ? "같이 탔어요" : "함께해요"}` : seatsText(item)}</h2>
            {item.roles.length ? <Roles roles={item.roles} /> : null}
            {!approval || inside ? <Team detail={detail} empty={!item.closed && !item.roles.length} busy={busy} onRemove={mine && !met ? setRemoving : undefined} /> : item.roles.length ? null : <p className={s.sub}>{item.capacity}명 가운데 {participantCount}명이 모였어요.</p>}
          </section>
          {removedMembers.length && !item.finished && !met ? (
            <section>
              <h2>내보낸 학생 {removedMembers.length}명</h2>
              <Removed members={removedMembers} busy={busy} onRestore={setRestoring} />
            </section>
          ) : null}
          {taxi && fare ? (
            <section>
              <h2>예상 요금 {won(fare)}</h2>
              {met && participantCount > 1 ? <p className={s.split}>{participantCount}명이 나누면 한 사람 <b>{won(shareOf(fare, participantCount))}</b>이에요.</p> : <Shares fare={fare} capacity={item.capacity} now={nowPeople} />}
              <FareNote />
            </section>
          ) : null}
          {together && !kind.meeting ? (
            <button type="button" className={s.meet} disabled={busy} onClick={() => void toRoom((roomId) => `${MEETS}/new?room=${roomId}`)}>
              <Icon name="calendar" /><span><strong>약속 시간 정하기</strong><small>되는 시간을 모아 첫 만남을 잡아요</small></span><Icon name="next" size={20} />
            </button>
          ) : null}
          {choosing && isOver(item) ? <p className={s.tip}>지원받는 날이 지났어요. 지원한 학생은 모집을 마치기 전까지 고를 수 있어요.</p> : null}
          {bottom ? <div className={t.dock}>{bottom.note ? <p>{bottom.note}</p> : null}<div>{bottom.acts}</div></div> : null}
        </aside>
      </article>
      <Dialog open={ask === "leave"} onClose={() => setAsk(null)} title={applied ? "지원을 취소할까요?" : "참여를 취소할까요?"}
        actions={<><Button onClick={() => setAsk(null)}>닫기</Button><Button variant="danger" onClick={() => { setAsk(null); void run(() => leaveGathering(id), applied ? "지원을 취소했어요" : "참여를 취소했어요"); }}>{applied ? "지원 취소하기" : "참여 취소하기"}</Button></>}>
        {applied ? "모집하는 동안에는 다시 지원할 수 있어요." : "단체 채팅방에서도 나가고 지난 대화는 다시 볼 수 없어요. 자리가 있으면 다시 참여할 수 있어요."}
      </Dialog>
      <Dialog open={ask === "close"} onClose={() => setAsk(null)} title="모집을 마칠까요?"
        actions={<><Button onClick={() => setAsk(null)}>닫기</Button><Button variant="danger" onClick={() => { setAsk(null); void run(() => closeGathering(id), "모집을 마쳤어요"); }}>모집 마치기</Button></>}>
        다시 모으려면 새 글을 올려야 해요. 함께하는 학생과 채팅방은 그대로 있어요.
      </Dialog>
      <Dialog open={!!removing} onClose={() => setRemoving(null)} title={removing ? `${shortName(removing.name)} 님을 내보낼까요?` : ""}
        actions={<><Button onClick={() => setRemoving(null)}>닫기</Button><Button variant="danger" onClick={() => { const { id: memberId } = removing!; setRemoving(null); void run(() => removeGatherMember(id, memberId), "내보냈어요"); }}>내보내기</Button></>}>
        단체 채팅방에서도 나가고, 내보낸 학생에게 알려요. {item.finished || isOver(item) ? "모집이 끝나서 새로 모으려면 새 글을 올려야 해요." : `자리가 다시 열리고, 이 학생은 내가 풀어 줄 때까지 이 글에 다시 ${again}할 수 없어요.`}
      </Dialog>
      <Dialog open={!!restoring} onClose={() => setRestoring(null)} title={restoring ? `${shortName(restoring.name)} 님이 다시 ${again}할 수 있게 할까요?` : ""}
        actions={<><Button onClick={() => setRestoring(null)}>닫기</Button><Button variant="main" onClick={() => { const { id: removalId } = restoring!; setRestoring(null); void run(() => restoreGatherMember(id, removalId), `이제 다시 ${again}할 수 있어요`); }}>풀어 주기</Button></>}>
        바로 함께하게 되지는 않아요. 이 학생에게 알리고, 자리가 있으면 직접 다시 {again}할 수 있어요.
      </Dialog>
    </div>
  );
}

function DetailSkeleton() {
  return (
    <div className={`${t.detail} ${s.detail}`} aria-busy="true">
      <BackLink className={`${c.back} hit`} label="같이 하기" home={GATHER} />
      <Waiting>
        <div className={t.stateLine}><Skeleton w="6em" /></div>
        <h1><Skeleton w="70%" /></h1>
        <p className={s.words}><Skeleton /><Skeleton w="60%" /></p>
        <FactsSkeleton className={t.facts} count={3} />
      </Waiting>
    </div>
  );
}
