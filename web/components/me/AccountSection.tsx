"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import s from "@/app/(app)/account.module.css";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { UsageStatsSwitch } from "@/components/UsageStatsSwitch";
import { addInterest, ApiError, logout, removeInterest, withdraw, type Me } from "@/lib/api";
import { attempt } from "@/lib/community";
import { INTERESTS } from "@/lib/interests";
import { useMe, useSetMe } from "@/lib/me";
import { setReturnPath } from "@/lib/returnPath";
import { markSignedOut } from "@/lib/signOut";
import { toast, toastError } from "@/lib/toast";
import { CareerGoal } from "./CareerGoal";
import m from "./me.module.css";

// 로그인은 학기가 끝나는 날 0시에 풀린다. 화면에는 그 전날을 적는다
function lastDay(expiresAt: string): string {
  const d = new Date(new Date(expiresAt).getTime() - 86_400_000);
  return new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", year: "numeric", month: "long", day: "numeric" }).format(d);
}

/** 관심 분야를 넣고 뺀다. 빼면 바로 다시 넣을 수 있다. 하나는 남아야 해서 마지막 하나는 뺄 수 없다 */
function Interests({ interests }: Pick<Me, "interests">) {
  const setMe = useSetMe(), [busy, setBusy] = useState(false), [adding, setAdding] = useState(false);
  const change = async (action: () => Promise<Me>, done: () => void) => {
    setBusy(true);
    if (await attempt(async () => setMe(await action()))) done();
    setBusy(false);
  };
  const add = (code: string) => change(() => addInterest(code), () => toast("관심 분야에 넣었어요"));
  const remove = (code: string) => change(() => removeInterest(code), () => toast("관심 분야에서 뺐어요", "undone", { label: "다시 넣기", onClick: () => void add(code) }));
  const rest = INTERESTS.filter(({ code }) => !interests.some((it) => it.code === code));
  return (
    <>
      {interests.length === 1 ? interests[0].label : <ul className={m.interests}>{interests.map((it) => <li key={it.code}>{it.label}<button type="button" aria-label={`${it.label} 빼기`} disabled={busy} onClick={() => void remove(it.code)}><Icon name="no" size={16} /></button></li>)}</ul>}
      {!rest.length ? null : adding ? (
        <span className={m.rest} role="group" aria-label="넣을 관심 분야">
          {rest.map(({ code, label }) => <Chip key={code} disabled={busy} onClick={() => void add(code)}>{label}</Chip>)}
        </span>
      ) : <span className={m.rest}><Button onClick={() => setAdding(true)}>관심 분야 더 넣기</Button></span>}
    </>
  );
}

/** 계정: 관심 분야, 로그인 기간, 이용 통계, 로그아웃과 탈퇴 */
export function AccountSection() {
  const me = useMe();
  const router = useRouter();
  const [leaving, setLeaving] = useState(false);

  async function leave(action: () => Promise<void>, failed: string) {
    try {
      await action();
      markSignedOut();
      setReturnPath("/"); // 스스로 나간 것이라 다시 로그인하면 홈부터 연다
      router.push("/login");
    } catch (err) {
      setLeaving(false);
      toastError(err instanceof ApiError ? err.message : failed);
    }
  }
  return (
    <>
      <dl className={s.dl}>
        <div><dt>학적</dt><dd>{me.major} · {me.grade}학년 · {me.enrollmentStatus}</dd></div>
        <div><dt>관심 분야</dt><dd><Interests interests={me.interests} /></dd></div>
        <div><dt>하고 싶은 일</dt><dd><CareerGoal /></dd></div>
        <div><dt>남은 크레딧</dt><dd>{me.credit.toLocaleString("ko-KR")}</dd></div>
        <div><dt>로그인</dt><dd>{lastDay(me.sessionExpiresAt)}까지 유지돼요</dd></div>
      </dl>
      <UsageStatsSwitch />
      <p className={s.acts}>
        <Button onClick={() => leave(logout, "지금은 로그아웃하지 못했어요. 잠시 뒤 다시 시도해 주세요.")}>로그아웃</Button>
        <Button variant="link" onClick={() => setLeaving(true)}>탈퇴하기</Button>
      </p>
      <Dialog open={leaving} onClose={() => setLeaving(false)} title="정말 탈퇴할까요?" actions={<>
        <Button onClick={() => setLeaving(false)}>닫기</Button>
        <Button variant="danger" onClick={() => leave(withdraw, "지금은 탈퇴하지 못했어요. 잠시 뒤 다시 시도해 주세요.")}>탈퇴하기</Button>
      </>}>
        커뮤니티와 피드에 쓴 글과 댓글, 스토리, 붙인 파일, 친구 목록, 보낸 문의, 저장한 공지와 관심 분야, 프로필, 포털과 학사정보시스템, 두드림, 집현캠퍼스에서 받은 정보, 남은 크레딧을 모두 지워요. 지운 정보는 되돌릴 수 없어요. 보낸 채팅 메시지와 파일은 대화한 학생이 볼 수 있게 이름 없이 남겨요. 올린 족보는 이미 산 학생이 받을 수 있게 이름 없이 남겨요. 단체 이름으로 올린 글과 스토리, 댓글은 누가 올렸는지 지우고 남겨요. 가입 크레딧과 일일 보상을 받은 기록은 학번을 알아볼 수 없게 바꿔 남기고, 이용 제한을 받은 기록은 학번과 함께 남겨요.
      </Dialog>
    </>
  );
}
