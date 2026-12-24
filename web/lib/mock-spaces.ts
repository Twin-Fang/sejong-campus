// 스터디룸과 S-Lounge 예약의 고정 응답. 학교에 아무것도 보내지 않는다. 방, 사람, 예약은 지어낸 값이고 새로 고치면 처음으로 돌아간다.
// sessionStorage의 cg_mock_case: space-term은 학기 중, space-full은 빈 방 없음, space-fail은 불러오지 못함, room-taken은 그사이 예약됨, space-unread는 예약번호를 읽지 못함, school-login은 학교 접속 끊김.
import { ApiError, type MySpaces, type SpaceDay, type SpaceKind, type SpaceRequest, type SpaceReservation, type SpaceRoom } from "./api";
import { checkSchool } from "./mock-classrooms";
import { localDate } from "./saves";
import { hourOf, toTime } from "./spaces";

const wait = <T,>(value: T) => new Promise<T>((r) => setTimeout(() => r(value), 150));
const isCase = (name: string) => sessionStorage.getItem("cg_mock_case") === name;
const HOLIDAYS = ["12-25", "01-01"];

type Room = Omit<SpaceRoom, "free">;
const room = (id: string, minPeople: number, maxPeople: number): Room => ({ id, name: id, minPeople, maxPeople, unread: false });
const ROOMS: Record<SpaceKind, Room[]> = {
  STUDY: [room("01", 6, 12), ...Array.from({ length: 12 }, (_, i) => room(String(i + 2).padStart(2, "0"), 3, 6))],
  LOUNGE: [...[1, 2, 8, 9, 10, 11, 12, 13, 14].map((n) => room(`SL${n}`, 3, 6)), ...[3, 4, 5, 6, 15, 16, 17, 18, 19].map((n) => room(`SL${n}`, 2, 4))],
};

const past = (id: string, kind: SpaceKind, name: string, date: string, start: string, end: string, status: SpaceReservation["status"]): SpaceReservation => ({ id, kind, room: name, date, start, end, status, cancelable: false });
let reservations: SpaceReservation[] = [
  past("S-1", "STUDY", "08", "2026-12-15", "13:00", "15:00", "USED"),
  past("S-2", "LOUNGE", "SL9", "2026-12-03", "16:00", "17:00", "NO_SHOW"),
];

function days(kind: SpaceKind): SpaceDay[] {
  const now = new Date(), vacation = !isCase("space-term");
  return Array.from({ length: 8 }, (_, i) => {
    const d = new Date(now.getFullYear(), now.getMonth(), now.getDate() + i), date = localDate(d), saturday = d.getDay() === 6;
    const closed = d.getDay() === 0 || HOLIDAYS.includes(date.slice(5)) || (vacation && saturday);
    if (closed) return { date, state: "CLOSED", vacation, start: null, end: null };
    if (vacation && kind === "LOUNGE") return { date, state: "FREE_USE", vacation, start: null, end: null };
    return { date, state: "OPEN", vacation, start: "10:00", end: vacation || saturday ? "16:00" : "21:00" };
  });
}
function rooms(kind: SpaceKind, date: string): SpaceRoom[] {
  const day = days(kind).find((d) => d.date === date);
  if (!day?.start || !day.end) return ROOMS[kind].map((r) => ({ ...r, free: [] }));
  const hours = Array.from({ length: hourOf(day.end) - hourOf(day.start) }, (_, i) => hourOf(day.start!) + i);
  const isFree = (r: Room, h: number) => !isCase("space-full") && Date.parse(`${date}T${toTime(h)}:00`) > Date.now()
    && ([...r.id].reduce((x, c) => x * 31 + c.charCodeAt(0), Number(date.slice(8)) * 7) + h * h * 5 + h) % 7 > 2
    && !reservations.some((it) => it.status === "RESERVED" && it.kind === kind && it.room === r.name && it.date === date && it.start <= toTime(h) && toTime(h) < it.end);
  return ROOMS[kind].map((r) => ({ ...r, free: hours.filter((h) => isFree(r, h)).map(toTime) }));
}

export async function getSpaceDays(kind: SpaceKind): Promise<SpaceDay[]> { await wait(null); return days(kind); }
export async function getSpaceRooms(kind: SpaceKind, date: string): Promise<SpaceRoom[]> {
  await wait(null);
  if (isCase("space-fail")) throw new ApiError(503, "SPACE_UNAVAILABLE", "학술정보원에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
  return rooms(kind, date);
}
export async function getSpaceReservations(): Promise<MySpaces> { await wait(null); checkSchool(); return isCase("space-unread") ? { reservations: reservations.map((r) => ({ ...r, id: null, cancelable: false })), incomplete: true } : { reservations, incomplete: false }; }
export async function reserveSpace({ kind, roomId, date, start, hours }: SpaceRequest): Promise<SpaceReservation> {
  await wait(null);
  checkSchool();
  const found = rooms(kind, date).find((r) => r.id === roomId), wanted = Array.from({ length: hours }, (_, i) => toTime(hourOf(start) + i));
  if (isCase("room-taken") || !found || !wanted.every((t) => found.free.includes(t))) throw new ApiError(409, "SPACE_TAKEN", "방금 다른 사람이 이 시간을 예약했어요. 다른 시간을 골라 주세요.");
  const made: SpaceReservation = { id: `S-${reservations.length + 1}`, kind, room: found.name, date, start, end: toTime(hourOf(start) + hours), status: "RESERVED", cancelable: true };
  reservations = [made, ...reservations];
  return made;
}
export async function cancelSpace(id: string): Promise<void> {
  await wait(null);
  checkSchool();
  reservations = reservations.map((r) => (r.id === id ? { ...r, status: "CANCELED", cancelable: false } : r));
}
