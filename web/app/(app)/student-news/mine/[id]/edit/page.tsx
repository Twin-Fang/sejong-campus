"use client";

import { use, useCallback } from "react";
import { Waiting } from "@/components/Skeleton";
import { LoadFailed } from "@/components/state/AppStates";
import { editDraft } from "@/components/studentNews/draft";
import { NewsForm } from "@/components/studentNews/NewsForm";
import s from "@/components/studentNews/studentNews.module.css";
import { getMyStudentNews } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";

export default function EditStudentNewsPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), { value, error } = useLoad(useCallback(() => getMyStudentNews(id).then((old) => ({ old, first: editDraft(old) })), [id]));
  if (error) return <LoadFailed title="소식을 불러오지 못했어요" desc={error} />;
  return value ? <NewsForm first={value.first} clubs={[]} groups={[]} old={value.old} /> : <Waiting><div className={s.page} /></Waiting>;
}
