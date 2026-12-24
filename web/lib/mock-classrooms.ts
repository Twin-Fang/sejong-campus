// 강의실 예약의 고정 응답. 학교에 아무것도 보내지 않는다. 예약은 화면을 새로 고치면 처음으로 돌아간다.
// sessionStorage의 cg_mock_case가 school-login이면 학교 접속이 끊긴 경우, room-taken이면 그사이 예약된 경우가 나온다.
import { ApiError, SCHOOL_LOGIN_REQUIRED, type Classroom, type ClassroomSlot, type Reservation, type ReservationForm } from "./api";

const wait = <T,>(value: T) => new Promise<T>((r) => setTimeout(() => r(value), 150));
export const isCase = (name: string) => sessionStorage.getItem("cg_mock_case") === name;
let connected = false;

const ROOMS: Classroom[] = [
  { id: "FA-1", building: "집현관", room: "307", capacity: 40, autoConfirmed: true, remark: null },
  { id: "FA-2", building: "광개토관", room: "110", capacity: 50, autoConfirmed: true, remark: null },
  { id: "FA-3", building: "광개토관", room: "210", capacity: 50, autoConfirmed: false, remark: null },
  { id: "FA-4", building: "이당관", room: "102", capacity: 50, autoConfirmed: true, remark: null },
  { id: "FA-5", building: "집현관", room: "407", capacity: 50, autoConfirmed: true, remark: "계단식 강의실" },
  { id: "FA-6", building: "충무관", room: "102", capacity: 65, autoConfirmed: true, remark: null },
  { id: "FA-7", building: "군자관", room: "106", capacity: 80, autoConfirmed: true, remark: null },
  { id: "FA-8", building: "광개토관", room: "106", capacity: 100, autoConfirmed: true, remark: null },
];
const ME = { studentId: "20000002", name: "테스트학생2", department: "소프트웨어학과" };
let reservations: Reservation[] = [
  { number: "2026000001", confirmed: true, building: "군자관", room: "106", date: "2026-10-05", start: "16:30", end: "18:30", people: 8, purpose: "동아리 스터디", organization: "코딩 동아리", professor: "김세종", phone: "010-0000-0000", ...ME },
];

export function checkSchool(): void {
  if (isCase("school-login") && !connected) throw new ApiError(428, SCHOOL_LOGIN_REQUIRED, "학교와 연결이 끊겼어요. 비밀번호를 넣으면 이어서 할 수 있어요.");
}
export async function connectSchool(): Promise<void> { await wait(null); connected = true; }
export async function findClassrooms(people: number): Promise<Classroom[]> { await wait(null); checkSchool(); return ROOMS.filter((r) => r.capacity >= people); }
export async function getReservations(): Promise<Reservation[]> { await wait(null); checkSchool(); return reservations; }
export async function reserveClassroom(classroomId: string, slot: ClassroomSlot, form: ReservationForm): Promise<Reservation> {
  await wait(null);
  checkSchool();
  if (isCase("room-taken")) throw new ApiError(409, "CLASSROOM_TAKEN", "방금 다른 사람이 이 시간을 예약했어요. 다른 강의실을 골라 주세요.");
  const room = ROOMS.find((r) => r.id === classroomId)!;
  const made: Reservation = { number: `202600000${reservations.length + 1}`, confirmed: room.autoConfirmed, building: room.building, room: room.room, ...slot, ...form, ...ME };
  reservations = [made, ...reservations];
  return made;
}
