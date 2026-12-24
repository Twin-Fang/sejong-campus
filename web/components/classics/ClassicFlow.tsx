"use client";

import { useState } from "react";
import { SchoolConnect } from "@/components/classroom/SchoolConnect";
import { useSchool } from "@/components/classroom/useSchool";
import { getClassicBooks, getClassicExams, getClassicProgress, type ClassicBook, type ClassicExam } from "@/lib/api";
import { byNeed } from "@/lib/classics";
import { BookPicker } from "./BookPicker";
import { ClassicConfirm } from "./ClassicConfirm";
import { ClassicHome } from "./ClassicHome";
import { ExamPicker } from "./ExamPicker";

export type PickedExam = ClassicExam & { id: string };
type Step = "home" | "book" | "exam" | "confirm";

/** 고전독서 인증 현황에서 책, 날짜와 시간, 확인까지 한 화면씩 넘어간다. 고른 것은 뒤로 가도 남는다. */
export function ClassicFlow() {
  const progress = useSchool(getClassicProgress, "progress"), books = useSchool(getClassicBooks, "books"), exams = useSchool(getClassicExams, "exams");
  const [step, setStep] = useState<Step>("home");
  const [area, setArea] = useState(""), [query, setQuery] = useState("");
  const [book, setBook] = useState<ClassicBook | null>(null), [exam, setExam] = useState<PickedExam | null>(null);
  const go = (next: Step) => { setStep(next); scrollTo(0, 0); };
  const reload = () => { progress.reload(); books.reload(); exams.reload(); };

  if (progress.disconnected || books.disconnected || exams.disconnected) return <SchoolConnect onConnected={reload} />;
  if (step === "book") {
    const areas = byNeed(progress.data?.areas ?? []);
    return <BookPicker areas={areas} books={books} area={area || areas[0]?.name} onArea={setArea} query={query} onQuery={setQuery} picked={book} onPick={setBook} onBack={() => go("home")} onNext={() => go("exam")} />;
  }
  if (step === "exam" && book) return <ExamPicker exams={exams} picked={exam} onPick={setExam} onBack={() => go("book")} onNext={() => go("confirm")} />;
  if (step === "confirm" && book && exam) return (
    <ClassicConfirm book={book} exam={exam} onBack={() => go("exam")} onDisconnected={reload}
      onFull={() => { setExam(null); exams.reload(); go("exam"); }}
      onLeave={() => { setBook(null); setExam(null); reload(); go("home"); }} />
  );
  return <ClassicHome progress={progress} hasExam={exams.data ? exams.data.length > 0 : null} onChanged={reload} onStart={() => go("book")} />;
}
