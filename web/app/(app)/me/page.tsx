"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { AcademicSection } from "@/components/me/AcademicSection";
import { ActivitySection, ActivitySkeleton } from "@/components/me/ActivitySection";
import { CompetencySection } from "@/components/me/CompetencySection";
import { ProfileSection } from "@/components/me/ProfileSection";
import { ApiError, getActivity, logout, withdraw, type Activity } from "@/lib/api";
import { useMe } from "@/lib/me";
import { setReturnPath } from "@/lib/returnPath";
import { toast } from "@/lib/toast";
import s from "../account.module.css";

// 로그인은 학기가 끝나는 날 0시에 풀린다. 화면에는 그 전날을 적는다
function lastDay(expiresAt: string): string {
  const d = new Date(new Date(expiresAt).getTime() - 86_400_000);
  return new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", year: "numeric", month: "long", day: "numeric" }).format(d);
}

export default function MePage() {
  const me = useMe();
  const router = useRouter();
  const [leaving, setLeaving] = useState(false);
  const [activity, setActivity] = useState<Activity | null>(null);
  const [failed, setFailed] = useState(false);
  // 평점이나 어학 점수를 고치면 지원할 수 있는 공지의 수가 달라져서 다시 받는다
  useEffect(() => {
    let alive = true;
    getActivity().then((found) => { if (alive) { setActivity(found); setFailed(false); } }, () => { if (alive) setFailed(true); });
    return () => { alive = false; };
  }, [me.gpa, me.language, me.secondMajor]);

  async function leave(action: () => Promise<void>, failed: string) {
    try {
      await action();
      setReturnPath("/"); // 스스로 나간 것이라 다시 로그인하면 홈부터 연다
      router.push("/login");
    } catch (err) {
      setLeaving(false);
      toast(err instanceof ApiError ? err.message : failed);
    }
  }
  return (
    <div className={s.page}>
      <h1>{me.name}</h1>
      <p className={s.sub}>{me.major} · {me.grade}학년 · {me.enrollmentStatus}</p>
      <dl className={s.nums}>
        <div><dt>지금 지원할 수 있는 공지</dt><dd>{activity?.eligibleNow ?? "–"}</dd></div>
        <div><dt>저장한 공지</dt><dd>{activity?.saved ?? "–"}</dd></div>
        <div><dt>이번 주 마감</dt><dd>{activity?.closingThisWeek ?? "–"}</dd></div>
      </dl>
      <AcademicSection />
      <CompetencySection />
      <ProfileSection />
      <section className={s.sec}>
        <h2>내 활동</h2>
        {activity ? <ActivitySection groups={activity.byCategory} /> : failed ? <p className={s.none}>지금은 내 활동을 불러오지 못했어요. 잠시 뒤 다시 열어 주세요.</p> : <ActivitySkeleton />}
      </section>
      <section className={s.sec}>
        <h2>계정</h2>
        <dl className={s.dl}>
          <div><dt>관심 분야</dt><dd>{me.interests.map((i) => i.label).join(" · ")}</dd></div>
          <div><dt>하고 싶은 일</dt><dd>{me.careerGoal || "아직 적지 않았어요"}</dd></div>
          <div><dt>오늘 남은 질문</dt><dd>{me.remainingToday}번</dd></div>
          <div><dt>로그인</dt><dd>{lastDay(me.sessionExpiresAt)}까지 유지돼요</dd></div>
        </dl>
      </section>
      <p className={s.acts}>
        <Button onClick={() => leave(logout, "지금은 로그아웃하지 못했어요. 잠시 뒤 다시 시도해 주세요.")}>로그아웃</Button>
        <Button variant="link" onClick={() => setLeaving(true)}>탈퇴하기</Button>
      </p>
      <Dialog open={leaving} onClose={() => setLeaving(false)} title="정말 탈퇴할까요?" actions={<>
        <Button onClick={() => setLeaving(false)}>닫기</Button>
        <Button variant="danger" onClick={() => leave(withdraw, "지금은 탈퇴하지 못했어요. 잠시 뒤 다시 시도해 주세요.")}>탈퇴하기</Button>
      </>}>
        저장한 공지와 관심 분야, 포털과 학사정보시스템, 두드림에서 받은 정보를 모두 지워요. 지운 정보는 되돌릴 수 없어요.
      </Dialog>
    </div>
  );
}
