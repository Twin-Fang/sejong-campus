"use client";

import Link from "next/link";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { StateScreen } from "@/components/state/StateScreen";
import ui from "@/components/ui.module.css";
import { ApiError } from "@/lib/api";
import { reasonOf } from "@/lib/community";

/** 과목이나 글을 받지 못했다. 연결을 끊은 뒤 알림을 눌렀으면 연결부터 하게 한다 */
export function CourseFailed({ error, title }: { error: unknown; title: string }) {
  if (error instanceof ApiError && error.reason === "ECAMPUS_NOT_CONNECTED") return <StateScreen tabs art="gone" title="집현캠퍼스를 연결해 주세요" desc="연결하면 과목 공지와 마감을 볼 수 있어요." main={<Link href="/courses/connect" className={`${ui.btn} ${ui.main}`}>집현캠퍼스 연결하기</Link>} />;
  if (error instanceof ApiError && (error.status === 404 || error.status === 400)) return <Missing title={title} />;
  return <LoadFailed title="집현캠퍼스 소식을 불러오지 못했어요" desc={reasonOf(error)} />;
}
