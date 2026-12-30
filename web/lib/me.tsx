"use client";

import { usePathname, useRouter } from "next/navigation";
import { createContext, useContext, useEffect, useState, type Dispatch, type ReactNode, type SetStateAction } from "react";
import { LoadFailed } from "@/components/state/AppStates";
import { getMe, SIGNED_OUT, type Me } from "./api";
import { reasonOf } from "./community";
import { setReturnPath } from "./returnPath";
import { reloadAfterSignOut } from "./signOut";
import { toast } from "./toast";

const MeContext = createContext<Me | null>(null);
const SetMeContext = createContext<Dispatch<SetStateAction<Me | null | undefined>>>(() => {});
/** 로그인하지 않아도 볼 수 있는 화면(홈, 수업, 커뮤니티 첫 화면, 관심 지도, 공지 목록과 상세, 대학원(연구실 모집 글은 빼고), 신입생, 처리방침, 탈퇴 안내, 저작권 삭제 요청, 친구 초대 링크, 세종 앱 모음 목록과 소개, 동아리 목록과 소개, 공간 예약의 빈 방과 열람실, 미니게임의 혼자 하기와 구경하는 방, 구경하는 퀴즈 방). 그 밖의 화면은 로그인 화면으로 보낸다. */
const isOpen = (path: string) => path === "/" || path === "/study" || path === "/community" || path === "/map" || path === "/notices" || path.startsWith("/notices/") || (path.startsWith("/graduate") && !path.startsWith("/graduate/recruits")) || path === "/freshman" || path === "/privacy" || path === "/withdraw" || path === "/invite" || path === "/takedown" || /^\/classrooms(\/(study|lounge|reading))?$/.test(path) || /^\/clubs(\/(?!mine$|apply$|chat$|join$)[^/]+)?$/.test(path) || /^\/services(\/(?!new$|mine$)[^/]+)?$/.test(path) || /^\/games(\/(?!new$).+)?$/.test(path) || path.startsWith("/quizzes/rooms/");

/** 로그인한 학생. 로그인해야 보이는 화면에서만 쓴다. */
export function useMe(): Me {
  const me = useContext(MeContext);
  if (!me) throw new Error("useMe는 로그인해야 보이는 화면에서만 쓸 수 있어요.");
  return me;
}
/** 로그인했으면 그 학생, 아니면 null. 홈과 머리줄처럼 둘 다 그리는 곳에서 쓴다. */
export const useMaybeMe = (): Me | null => useContext(MeContext);
/** 내 정보를 고친 뒤 서버가 돌려준 값으로 바꿔 넣는다(saveProfile, addInterest, 질문 뒤 남은 크레딧). */
export const useSetMe = () => useContext(SetMeContext);

const today = () => new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul" }).format(new Date());

/** 로그인했는지 확인한다. 확인하는 동안에는 아무것도 그리지 않고, 안 했거나 쓰는 중에 풀렸으면 열린 화면만 그리고 나머지는 로그인 화면으로 보낸다. 확인하지 못했으면 로그인으로 보내지 않고 다시 시도하게 한다. */
export function MeGate({ children }: { children: ReactNode }) {
  const router = useRouter(), path = usePathname(), open = isOpen(path);
  const [me, setMe] = useState<Me | null | undefined>(undefined); // undefined는 확인하는 중
  const [error, setError] = useState("");
  useEffect(() => {
    let alive = true;
    let day = today();
    const load = () => getMe().then((found) => {
      if (alive) setMe(found ?? null);
      if (found?.dailyReward) toast(`오늘의 크레딧 ${found.dailyReward.toLocaleString("ko-KR")}개를 받았어요`);
    });
    load().catch((err) => { if (alive) setError(reasonOf(err)); });
    const onSignedOut = () => setMe(null);
    window.addEventListener(SIGNED_OUT, onSignedOut);
    // 화면을 켜 둔 채 자정을 넘겨도 다시 볼 때 일일 보상을 받는다. 실패하면 보던 화면을 그대로 둔다
    const onVisible = () => {
      if (document.visibilityState !== "visible" || day === today()) return;
      day = today();
      load().catch(() => {});
    };
    document.addEventListener("visibilitychange", onVisible);
    return () => { alive = false; window.removeEventListener(SIGNED_OUT, onSignedOut); document.removeEventListener("visibilitychange", onVisible); };
  }, []);
  useEffect(reloadAfterSignOut, []);
  useEffect(() => { setReturnPath(path); }, [path]);
  useEffect(() => {
    if (me !== null || open) return;
    setReturnPath(path + location.search + location.hash); // 고른 연구실은 ? 뒤에, 내 정보의 탭은 # 뒤에 있다
    router.replace("/login");
  }, [me, open, path, router]);
  if (me === undefined && error && !open) return <LoadFailed title="내 정보를 불러오지 못했어요" desc={error} />;
  return (me === undefined && !error) || (!me && !open) ? null : <MeContext.Provider value={me ?? null}><SetMeContext.Provider value={setMe}>{children}</SetMeContext.Provider></MeContext.Provider>;
}
