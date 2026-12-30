"use client";

import { Badge } from "@mantine/core";
import { useCallback } from "react";
import { getReportedStudentNews } from "@/lib/api";
import { REASONS } from "@/lib/studentNews";
import { AdminLink as Link } from "../AdminLink";
import { fullTime } from "../members/format";
import m from "../members/members.module.css";
import { PagedList } from "../members/PagedList";

/** 신고된 학생 소식. 내리거나 문제없음으로 두는 일은 그 소식의 화면에서 한다 */
export function StudentNewsReportList({ open }: { open: boolean }) {
  const load = useCallback((page: number) => getReportedStudentNews(open, page), [open]);
  return (
    <PagedList load={load} unit="건" empty={open ? "확인할 신고를 모두 봤어요" : "처리한 신고가 여기에 모여요"}>
      {(rows) => (
        <ul className={m.list}>
          {rows.map((it) => (
            <li key={it.id}>
              <Link href={`/admin/student-news/${it.id}`}>{it.title}</Link> <Badge color={it.visible ? "green" : "gray"}>{it.visible ? "올라가 있어요" : "보이지 않아요"}</Badge>
              <p>{REASONS.filter(({ value }) => it.reasons.includes(value)).map(({ label }) => label).join(", ")}</p>
              <p className={m.meta}>{it.hostName} · {fullTime(it.reportedAt)}에 신고받았어요{it.handledAt ? ` · ${it.handledBy} 님이 ${fullTime(it.handledAt)}에 처리했어요` : ""}</p>
            </li>
          ))}
        </ul>
      )}
    </PagedList>
  );
}
