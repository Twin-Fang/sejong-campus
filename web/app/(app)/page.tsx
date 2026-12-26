"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { useCallback, useEffect, useLayoutEffect, useMemo, useRef, useState } from "react";
import { BannerSlot } from "@/components/banner/BannerSlot";
import { Composer } from "@/components/Composer";
import { BuildingNames } from "@/components/home/BuildingNames";
import { Calendar } from "@/components/home/Calendar";
import { Outside, type ContestRows, type OutsideKind } from "@/components/home/Contests";
import { CourseDeadlines } from "@/components/home/CourseDeadlines";
import { FitNotices } from "@/components/home/FitNotices";
import { BuildingsSkeleton, CalendarSkeleton, TodaySkeleton } from "@/components/home/HomeSkeleton";
import { MyKnowledge } from "@/components/home/MyKnowledge";
import { OpenNotices, type OpenView } from "@/components/home/OpenNotices";
import { ScrollSpy } from "@/components/home/ScrollSpy";
import { Shortcuts } from "@/components/home/Shortcuts";
import { TodayTodos } from "@/components/home/TodayTodos";
import { UpcomingNotices } from "@/components/home/UpcomingNotices";
import { TodayCampus } from "@/components/home/TodayCampus";
import { Icon } from "@/components/Icon";
import { CampusMap, type MapController } from "@/components/map/CampusMap";
import { SectionFailed } from "@/components/state/AppStates";
import { HomeNews } from "@/components/studentNews/HomeNews";
import { campusBuildings, getActivities, getCampusMap, getContests, getHome, getSaves, SAVES_CHANGED, type CampusMapData, type HomeData } from "@/lib/api";
import { setPendingQuestion } from "@/lib/ask";
import { liveMap } from "@/lib/campus";
import { useMaybeMe } from "@/lib/me";
import { useMissionBoard } from "@/lib/missions";
import { localDate } from "@/lib/saves";
import { getSchedule, type ScheduleRow } from "@/lib/schedule";
import s from "./home.module.css";

const EXAMPLES = ["교환학생 신청 언제까지야", "이번 주에 마감하는 장학금 알려줘"];
const NO_HOME: HomeData = { open: { rows: [], total: 0, categories: [] }, upcoming: [], closingToday: [], recommended: [], eligibleNow: 0, knowledge: { groups: [], saved: 0, closingThisWeek: 0 }, unlocks: { gpa: 0, language: 0, secondMajor: 0 } };
const NO_MAP: CampusMapData = { boundary: [], buildings: campusBuildings(), events: { now: [], upcoming: [] } };

// 공지나 분야 화면에 다녀오면(뒤로) 홈을 보던 자리로 돌아온다. 홈은 자료를 받은 뒤에야 길이가 생겨서 브라우저가 스스로 되돌리지 못한다
let leftAt = 0, leftOpen: OpenView | null = null, popped = false;
if (typeof window !== "undefined") {
  addEventListener("popstate", () => { popped = true; });
  // 화면 안의 것을 눌러 옮겨 가면 뒤로 온 것이 아니다("뒤로" 버튼은 누른 다음에 popstate가 와서 다시 켜진다)
  addEventListener("click", () => { popped = false; }, true);
}

export default function HomePage() {
  const router = useRouter(), me = useMaybeMe(), missions = useMissionBoard();
  const [campus, setCampus] = useState<CampusMapData | null>(null);
  const [home, setHome] = useState<HomeData | null>(null);
  const [schedule, setSchedule] = useState<ScheduleRow[] | null>(null);
  const [outside, setOutside] = useState<Record<OutsideKind, ContestRows>>({ contest: null, activity: null });
  const [question, setQuestion] = useState("");
  const [pointed, setPointed] = useState<string[] | null>(null);
  const input = useRef<HTMLTextAreaElement>(null);
  const map = useRef<MapController | null>(null);
  // 지도의 건물을 누르면 관심 지도에서 그 건물을 연다. 빈 땅(null)은 그대로 둔다
  function openBuilding(name: string | null) {
    if (name) router.push(`/map?building=${encodeURIComponent(name)}`);
  }
  // 건물 목록의 줄을 누르면 스크롤 움직임 없이 맨 위 지도로 바로 옮겨 가고, 그 건물이 천천히 짙어졌다 돌아오기를 몇 번 하고 끝난다
  function show(name: string) {
    scrollTo({ top: 0, behavior: "instant" });
    map.current?.pulse(name);
  }

  useEffect(() => {
    // 건물 응답을 받지 못하면 배경 지도만 그리고 안내 없이 그대로 쓴다
    getCampusMap().then(setCampus, () => setCampus(NO_MAP));
    // 오늘 마감은 로그인 전에는 전체 기준이고, 로그인하면 저장했거나 지원할 수 있는 공지로 바뀌어서 다시 부른다
    getHome().then(setHome, () => setHome(NO_HOME));
    getSchedule(me ? getSaves() : Promise.resolve([])).then(setSchedule);
  }, [me]);

  // 공모전과 대외활동은 AI 서버를 거쳐 늦거나 실패할 수 있다. 다른 구역과, 그리고 서로 따로 부른다. 관심 분야를 고르면 me가 바뀌어 다시 부른다
  const student = me?.role === "STUDENT";
  const loadOutside = useCallback((kind: OutsideKind) => {
    const put = (rows: ContestRows) => setOutside((o) => ({ ...o, [kind]: rows }));
    (kind === "contest" ? getContests : getActivities)().then(put, () => put("failed"));
  }, []);
  useEffect(() => { if (student) { loadOutside("contest"); loadOutside("activity"); } }, [me, student, loadOutside]);

  useEffect(() => {
    const reload = () => { getHome().then(setHome, () => {}); };
    addEventListener(SAVES_CHANGED, reload);
    return () => removeEventListener(SAVES_CHANGED, reload);
  }, []);

  const ready = campus !== null && home !== null && schedule !== null;
  // useLayoutEffect: 홈이 치워지는 바로 그때 듣기를 끊는다. useEffect면 다음 화면이 그려진 뒤에야 끊겨, 짧은 다음 화면에 맞춰 줄어든 값이 적힌다
  useLayoutEffect(() => {
    if (!ready) return;
    if (popped && leftAt > 0) scrollTo({ top: leftAt, behavior: "instant" });
    // 새로 연 홈은 접힌 목록으로 시작하므로 전에 펼친 것을 잊는다
    if (!popped) leftOpen = null;
    popped = false;
    // 자료가 다 그려진 뒤의 자리만 적는다(그 전에는 화면이 짧아 브라우저가 줄여 놓은 값이 들어온다)
    const moved = () => { leftAt = scrollY; };
    addEventListener("scroll", moved, { passive: true });
    return () => removeEventListener("scroll", moved);
  }, [ready]);

  const all = useMemo(() => liveMap(campus?.events.now ?? []), [campus]);
  // 행사 줄을 짚으면 그 행사가 열리는 건물만 남는다
  const live = useMemo(() => (pointed ? Object.fromEntries(pointed.filter((n) => all[n]).map((n) => [n, all[n]])) : all), [all, pointed]);

  function ask(text: string) {
    // 로그인 전이면 질문을 들고 로그인부터 한다. 로그인하면 바로 답 화면으로 간다
    setPendingQuestion(text);
    router.push(me ? "/search" : "/login");
  }
  // 받지 못한 것과 정말 없는 것은 다르다. 받지 못했으면 "없어요"와 0건을 말하지 않는다
  const failed = home === NO_HOME || home?.closingToday === null || campus === NO_MAP;
  const eligible = home?.eligibleNow ?? 0, mine = me !== null && home !== null && home !== NO_HOME;
  const found = mine && student ? [outside.contest, outside.activity].reduce((n, rows) => n + (Array.isArray(rows) ? rows.length : 0), 0) : 0;
  // 앱의 홈과 같이, 오늘 끝나는 학사일정 가운데 신청만 마감으로 센다
  const due = me && schedule ? schedule.filter((r) => !r.saved && r.to === localDate() && r.title.includes("신청")).map((r) => r.title) : [];
  const closing = home?.closingToday ? home.closingToday.length + due.length : null;
  const open = home?.open ?? NO_HOME.open;
  const sections = [
    { id: "top", label: "처음" }, { id: "today", label: "오늘의 캠퍼스" },
    ...(campus && home && schedule?.length ? [{ id: "calendar", label: "학사일정" }] : []),
    ...(open.total > 0 ? [{ id: "open", label: "지금 신청" }] : []),
    ...(home?.upcoming.length ? [{ id: "upcoming", label: "곧 올라올 공지" }] : []),
    ...(mine ? [{ id: "fit", label: "나에게 맞는 공지" }, ...(student ? [{ id: "outside", label: "공모전·대외활동" }] : []), { id: "know", label: "내 브레인" }] : []),
    { id: "buildings", label: "캠퍼스 건물" }, { id: "ask", label: "물어보기" },
  ];
  return (
    <div>
      <ScrollSpy sections={sections} inverse="ask" />
      <section className={s.hero} id="top">
        <CampusMap buildings={campus?.buildings ?? null} live={live} fitW={1.12} fitH={0.66} landmarks onPick={openBuilding} onReady={(m) => { map.current = m; }} />
        <div className={s.title}>
          <h1>지금 캠퍼스에서<br />무슨 일이 있나요?</h1>
          {mine && schedule && (closing !== null || eligible > 0) ? <p className={s.mine}>{me.name} 님, {closing === null ? null : <>오늘 마감이 <b>{closing}건</b></>}{eligible > 0 ? <>{closing === null ? "" : ", "}지원할 수 있는 공지가 <b>{eligible}건</b></> : null} 있어요.</p> : null}
          {me && missions?.claimable ? <Link className={s.jump} href="/me#credit">받을 수 있는 {missions.claimable.toLocaleString("ko-KR")} 크레딧이 있어요<Icon name="arrow" /></Link> : null}
          {student && me?.grade?.trim() === "1" ? <Link className={s.jump} href="/freshman">1학년이 챙길 일 보기<Icon name="arrow" /></Link> : null}
          {/* 학교 밖 구역은 한참 아래라 첫 화면에서 바로 가게 한다 */}
          {found > 0 ? <a className={s.jump} href="#outside">학교 밖 공모전·대외활동 {found}건 보기<Icon name="down" /></a> : null}
        </div>
        <Composer value={question} onChange={setQuestion} onAsk={ask} examples={EXAMPLES} inputRef={input}>
          <a className={s.cue} href="#today"><Icon name="down" />오늘의 캠퍼스</a>
        </Composer>
        <p className={s.osm}>© OpenStreetMap contributors</p>
      </section>
      <Shortcuts />
      <BannerSlot place="HOME" />
      {me ? <HomeNews /> : null}
      {student ? <><TodayTodos /><CourseDeadlines /></> : null}
      {campus && home ? <TodayCampus events={campus.events.now} closing={home.closingToday ?? []} due={due} failed={failed} onPoint={setPointed} /> : <TodaySkeleton />}
      {schedule?.length === 0 ? null : campus && home && schedule ? <Calendar rows={schedule} /> : <CalendarSkeleton />}
      {campus && open.total > 0 ? <OpenNotices key={me?.major ?? ""} first={open} categories={open.categories} major={me?.major} left={popped ? leftOpen : null} onView={(view) => { leftOpen = view; }} /> : null}
      {campus && home?.upcoming.length ? <UpcomingNotices rows={home.upcoming} /> : null}
      {mine ? <FitNotices rows={home.recommended} /> : null}
      {mine && student ? <Outside rows={outside} onRetry={(kind) => { setOutside((o) => ({ ...o, [kind]: null })); loadOutside(kind); }} /> : null}
      {!mine ? null : home.knowledge ? <MyKnowledge knowledge={home.knowledge} unlocks={home.unlocks} me={me} /> : (
        <section className={s.sec} id="know"><h2>내 브레인</h2><SectionFailed className={s.none} message="저장하고 열어 본 공지를 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요." /></section>
      )}
      {campus ? <BuildingNames buildings={campus.buildings} onShow={show} /> : <BuildingsSkeleton />}
      <section className={`${s.sec} ${s.end}`} id="ask">
        <h2>더 궁금한 게 있나요?</h2>
        <p>공지를 하나씩 찾아보지 않아도 돼요. 물어보면 근거가 된 공지와 함께 알려 드려요.</p>
        {/* 맨 위 질문창으로 올라가 바로 적게 한다 */}
        <button type="button" className={`${s.ask} hit`} onClick={() => { scrollTo({ top: 0, behavior: "instant" }); input.current?.focus(); }}>교내 정보를 물어보세요<i><Icon name="arrow" /></i></button>
      </section>
    </div>
  );
}
