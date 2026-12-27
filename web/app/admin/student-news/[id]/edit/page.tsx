"use client";

import { useParams } from "next/navigation";
import { useCallback } from "react";
import { toDraft } from "@/components/studentNews/draft";
import { adminStudentNewsPosterUrl, getAdminStudentNews } from "@/lib/api";
import { hostName } from "@/lib/studentNews";
import { useLoad } from "../../../useLoad";
import { StudentNewsAdminForm } from "../../Form";
import { contentOf } from "../../parts";

export default function EditStudentNewsAdminPage() {
  const { id } = useParams<{ id: string }>(), { data: it, error } = useLoad(useCallback(() => getAdminStudentNews(id), [id]));
  if (error) return <p role="alert">{error}</p>;
  if (!it) return <p role="status">불러오고 있어요</p>;
  const { host } = it.detail.news, content = contentOf(it);
  // 동아리나 단체 이름으로 올린 소식을 본인 이름으로 바꾸면 신청한 학생의 이름이 보인다
  return <StudentNewsAdminForm id={id} group={host.group} applicant={host.club || host.group ? it.applicant?.name : undefined} self={host.member ? hostName(host) : it.applicant?.name ?? "세종캠퍼스"} first={toDraft(content, host, content.posterIds.map((poster) => ({ id: poster, url: adminStudentNewsPosterUrl(id, poster) })))} />;
}
