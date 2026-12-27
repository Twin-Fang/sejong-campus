// PC 화면과 휴대폰 화면이 함께 쓰는 값과 표기
import type { Lecture } from "@/lib/api";
import type { Subject } from "@/lib/registration";
import type { PracticeState } from "./usePractice";

export type ScreenProps = { practice: PracticeState; year: number; termName: string };
export const MAX_CREDITS = 18;
export const WARNING = "※ 수강신청한 과목을 매매 또는 교환하는 행위는 본교 교육이념과 목표에도 어긋날 뿐만 아니라 학칙에 의해서도 처벌받을 수 있습니다. 따라서 수강신청 매매나 거래를 하지 마시기 바랍니다.";

/** 강의 자료에 이론, 실습 시간이 없어 학점만 쓴다 */
export const creditText = (lecture: Lecture) => lecture.credits.toFixed(1);
export const creditsOf = (subjects: Subject[]) => subjects.reduce((sum, it) => sum + it.lecture.credits, 0);
export const sessionText = (left: number) => `[00:${String(Math.floor(left / 60)).padStart(2, "0")}:${String(left % 60).padStart(2, "0")}]`;
