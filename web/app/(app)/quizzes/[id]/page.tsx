"use client";

import { useParams } from "next/navigation";
import { useCallback } from "react";
import { Editor } from "@/components/quiz/Editor";
import s from "@/components/quiz/quiz.module.css";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, getQuiz } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";

/** 퀴즈 만들기와 고치기 */
export default function QuizPage() {
  const { id } = useParams<{ id: string }>(), { value, error, failure } = useLoad(useCallback(() => getQuiz(id), [id]));
  if (failure instanceof ApiError && [400, 404].includes(failure.status)) return <Missing title="퀴즈를 찾지 못했어요" />;
  if (error) return <LoadFailed title="퀴즈를 불러오지 못했어요" desc={error} />;
  return value ? <Editor quiz={value} /> : <div className={s.page}><Waiting><h1 className={s.title}><Skeleton w="8em" /></h1><Skeleton w="100%" h="300px" radius="16" /></Waiting></div>;
}
