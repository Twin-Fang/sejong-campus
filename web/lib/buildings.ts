// 캠퍼스 건물의 고정 자료(이름, 층수, 바닥 윤곽, 번호, 덩어리). 운영과 고정 응답이 같이 쓴다. 서버의 행사와 공지는 건물 이름으로 잇는다.
import buildingsFile from "@/mocks/campus-buildings.json";
import { unproject } from "./map/project";
import { GATE, SHAPES } from "./mock-shapes";

// 건물 바닥은 시안의 자료(미터)다. 그릴 때 경도·위도로 되돌린다. © OpenStreetMap contributors
// 사람이 조사해 등록한 값(docs/reference/sejong-building-shapes.md). OpenStreetMap 자료 위에 덮어쓴다
// OpenStreetMap의 "주차타워"는 애지헌 옆 시계탑인 대양타워다(위치와 12×13m 윤곽, 사진으로 맞춤). 주차 건물은 "주차빌딩"이 따로 있다
const RENAMED: Record<string, string> = { 주차타워: "대양타워" };
// 층수: 대양AI센터 12(위키백과 층별 설명), 박물관 5(민족문화대백과), 군자관 6(학교 영문 시설 안내). 대양타워 9는 사진으로 어림한 탑 몸통 높이다(미확인)
const SURVEYED_FLOORS: Record<string, number> = { 대양AI센터: 12, 박물관: 5, 군자관: 6, 대양타워: 9 };
// 학교 캠퍼스 맵의 건물 번호. 그 지도에 없는 건물(외국인교직원 기숙사, 사임관)은 번호가 없다. 새날관 29는 학생회관(28)과 무방관(30) 사이라는 목록 순서로 넣었다
const NUMBERS: Record<string, number> = { 집현관: 1, 대양홀: 2, 모짜르트홀: 3, 김원관: 4, 군자관: 5, 광개토관: 6, 이당관: 7, 진관홀: 8, 용덕관: 9, 홍진구조실험센터: 10, "별관 평생교육원": 12, 영실관: 14, 충무관: 15, 율곡관: 16, 다산관: 17, 주차빌딩: 18, "동천관 학술정보원": 19, 우정당: 20, 박물관: 21, 대양타워: 23, 애지헌: 24, 대양AI센터: 25, 세종관: 27, 학생회관: 28, 새날관: 29, 무방관: 30 };

export const ROWS = [...(buildingsFile.buildings as { key?: string; name: string; floors: number; footprint: [number, number][] }[])
  .map((b) => ({ ...b, name: RENAMED[b.name] ?? b.name })).map((b) => ({ ...b, floors: SURVEYED_FLOORS[b.name] ?? b.floors })), GATE];

/** 지도에 넘기는 건물 모양. 행사와 공지 수, id는 부르는 쪽이 붙인다. */
export const shapeRow = (b: (typeof ROWS)[number]) => ({
  name: b.name || null, floors: b.floors > 0 ? b.floors : null, polygon: b.footprint.map(unproject), no: NUMBERS[b.name] ?? null,
  base: 0, parts: SHAPES[b.key ?? b.name]?.(b.footprint) ?? [],
});
