// 미션 API의 고정 응답. 새로 고치면 처음으로 돌아간다. 행사 코드는 SEJONG이다.
import { ApiError, type AdminMissionEvent, type Mission, type MissionBoard, type MissionClaim, type MissionEventInput } from "./api";
import { fail, getAdminMe, wait } from "./mock-admin";
import { earnMock, mockBalance } from "./mock-credits";

const mission = (id: string, title: string, description: string, amount: number, state: Mission["state"]): Mission =>
  ({ id, title, description, amount, state, method: null, url: null, endsAt: null });

let daily = [
  mission("visit", "오늘 들어오기", "들어오면 저절로 받아요", 10, "CLAIMED"),
  mission("ask", "AI에게 질문하기", "한 번 물어보면 돼요", 5, "READY"),
  mission("save", "공지 하나 저장하기", "마음에 드는 공지를 골라요", 5, "TODO"),
];
let once = [
  mission("profile", "프로필 채우기", "한 줄 소개나 자기소개를 적어요", 20, "READY"),
  mission("timetable", "시간표 만들기", "이번 학기 수업을 넣어요", 20, "CLAIMED"),
  mission("review", "첫 강의평 쓰기", "들은 수업을 알려 줘요", 20, "TODO"),
  mission("courses", "내 과목 연결하기", "과제와 영상 마감을 모아 봐요", 20, "TODO"),
  mission("friend", "첫 친구 만들기", "QR이나 이름으로 추가해요", 10, "TODO"),
  mission("feed", "피드에 첫 소식 올리기", "사진이나 스토리를 올려요", 10, "TODO"),
  mission("board", "게시판에서 첫인사하기", "글이나 댓글을 하나 남겨요", 10, "TODO"),
  mission("chat", "채팅에서 첫 메시지 보내기", "친구와 이야기를 나눠요", 10, "TODO"),
  mission("club", "관심 동아리 저장하기", "마음에 드는 동아리를 골라요", 10, "TODO"),
];
let events: Mission[] = [
  { ...mission("e1", "새로 나온 기능 둘러보기", "", 5, "TODO"), method: "LINK", url: "https://sejong-campus.chuseok22.com", endsAt: "2026-12-31T14:59:00Z" },
  { ...mission("e2", "해커톤 부스에서 코드 받기", "선착순 100명", 30, "TODO"), method: "CODE", endsAt: "2026-12-31T14:59:00Z" },
];
let milestones: MissionBoard["streak"]["milestones"] = [
  { id: "streak-3", day: 3, amount: 10, state: "CLAIMED" }, { id: "streak-7", day: 7, amount: 30, state: "TODO" },
  { id: "streak-14", day: 14, amount: 50, state: "TODO" }, { id: "streak-30", day: 30, amount: 100, state: "TODO" },
];

const ready = () => [...daily, ...once, ...events, ...milestones.map((m) => ({ ...m, title: `${m.day}일 연속 출석` }))].filter((m) => m.state === "READY");
const board = (): MissionBoard => ({
  balance: mockBalance(), claimable: ready().reduce((sum, m) => sum + m.amount, 0),
  streak: { days: 5, cycleDay: 5, milestones }, daily, once, events,
});

export const getMissions = (): Promise<MissionBoard> => wait(board());

export async function claimMission(id: string | null): Promise<MissionClaim> {
  const targets = ready().filter((m) => id === null || m.id === id);
  targets.forEach((m) => earnMock(events.some((e) => e.id === m.id) ? "EVENT" : m.id.startsWith("streak-") ? "STREAK" : "MISSION", m.amount, m.title));
  const claimed = <T extends { id: string }>(rows: T[]) => rows.map((row) => (targets.some((t) => t.id === row.id) ? { ...row, state: "CLAIMED" as const } : row));
  daily = claimed(daily); once = claimed(once); events = claimed(events); milestones = claimed(milestones);
  return wait({ amount: targets.reduce((sum, m) => sum + m.amount, 0), board: board() });
}

const done = (id: string) => { events = events.map((e) => (e.id === id && e.state === "TODO" ? { ...e, state: "READY" } : e)); };

export async function openMissionLink(id: string): Promise<void> {
  done(id);
  await wait(undefined);
}

export async function enterMissionCode(id: string, code: string): Promise<void> {
  await wait(undefined);
  if (code.trim().toUpperCase() !== "SEJONG") throw new ApiError(400, "MISSION_CODE_WRONG", "코드가 달라요.");
  done(id);
}

let adminEvents: AdminMissionEvent[] = [];

export async function getAdminMissionEvents(): Promise<AdminMissionEvent[]> {
  await getAdminMe();
  return wait(adminEvents);
}

export async function saveAdminMissionEvent(id: string | null, input: MissionEventInput): Promise<void> {
  await getAdminMe();
  if (input.endsAt <= input.startsAt) fail(400, "INVALID_REQUEST", "끝나는 때는 시작보다 뒤여야 해요.");
  adminEvents = id
    ? adminEvents.map((it) => (it.event.id === id ? { ...it, event: { ...input, id } } : it))
    : [{ event: { ...input, id: `a${adminEvents.length + 1}` }, participants: 0, paid: 0 }, ...adminEvents];
  await wait(undefined);
}
