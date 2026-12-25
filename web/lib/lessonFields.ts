// 시간표 칸에 과목명과 함께 보여 줄 것. 화면을 쓰는 방법이라 계정이 아니라 이 브라우저에 둔다.
import { useState } from "react";
import type { Lecture } from "./api";

export type LessonField = "code" | "room" | "instructor";
export const LESSON_FIELDS: { value: LessonField; label: string }[] = [
  { value: "code", label: "학수번호와 분반" }, { value: "room", label: "강의실" }, { value: "instructor", label: "교수" },
];
const KEY = "timetable.fields";

function load(): LessonField[] {
  const kept = localStorage.getItem(KEY);
  return kept === null ? ["room"] : LESSON_FIELDS.map((it) => it.value).filter((it) => kept.split(",").includes(it));
}

export function useLessonFields() {
  const [fields, setFields] = useState(load);
  const toggle = (field: LessonField) => {
    const next = fields.includes(field) ? fields.filter((it) => it !== field) : [...fields, field];
    setFields(next);
    localStorage.setItem(KEY, next.join(","));
  };
  return { fields, toggle };
}

/** 칸의 과목명 아래에 한 줄씩 적을 글 */
export const notesOf = (lecture: Lecture, fields: readonly LessonField[]) => [
  fields.includes("room") && lecture.room, fields.includes("instructor") && lecture.instructor, fields.includes("code") && `${lecture.courseNumber}-${lecture.section}`,
].filter((it): it is string => !!it);
