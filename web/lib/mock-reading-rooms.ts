// 열람실의 고정 응답. 자리는 지어낸 값이다.
// sessionStorage의 cg_mock_case: seat-none은 앉은 자리 없음, space-fail은 불러오지 못함, school-login은 학교 접속 끊김.
import { ApiError, type MySeat, type ReadingRoom, type ReadingRoomMap } from "./api";
import { checkSchool } from "./mock-classrooms";

const wait = <T,>(value: T) => new Promise<T>((r) => setTimeout(() => r(value), 150));
const isCase = (name: string) => sessionStorage.getItem("cg_mock_case") === name;
const ROOMS: ReadingRoom[] = [
  { id: 11, name: "제1열람실A", total: 87, free: 52 }, { id: 12, name: "제1열람실B", total: 102, free: 62 },
  { id: 13, name: "제2열람실", total: 111, free: 0 }, { id: 14, name: "제3열람실", total: 107, free: 41 },
];
function check() {
  if (isCase("space-fail")) throw new ApiError(503, "SPACE_UNAVAILABLE", "학술정보원에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
}

export async function getReadingRooms(): Promise<ReadingRoom[]> { await wait(null); check(); return ROOMS; }
export async function getReadingRoomMap(id: number): Promise<ReadingRoomMap> {
  await wait(null);
  check();
  const room = ROOMS.find((r) => r.id === id);
  if (!room) throw new ApiError(404, "RESOURCE_NOT_FOUND", "열람실을 찾지 못했어요. 목록에서 다시 골라 주세요.");
  const seats = Array.from({ length: room.total }, (_, i) => ({ number: i + 1, x: (i % 12) * 40 + (i % 12 > 5 ? 60 : 0), y: Math.floor(i / 12) * 60, free: i < room.free }));
  return { id, name: room.name, width: 535, height: Math.ceil(room.total / 12) * 60, seats };
}
export async function getMySeat(): Promise<MySeat> {
  await wait(null);
  checkSchool();
  return { seat: isCase("seat-none") ? null : { room: "제3열람실", number: 10, time: "14:00~20:00", extensions: 1 }, penalty: null };
}
