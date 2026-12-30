"use client";

import { useParams } from "next/navigation";
import type { ReactNode } from "react";
import a from "@/app/(app)/account.module.css";
import { BackLink } from "@/components/BackLink";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { Skeleton } from "@/components/Skeleton";
import { getReservations, type Reservation } from "@/lib/api";
import s from "./classroom.module.css";
import { SchoolConnect } from "./SchoolConnect";
import { useSchool } from "./useSchool";

/** 주소의 신청번호에 맞는 내 예약을 읽어 그린다. reload를 부르면 다시 읽고, 학교 접속이 끊겼으면 잇는 화면이 나온다. */
export function OneReservation({ children }: { children: (reservation: Reservation, reload: () => void) => ReactNode }) {
  const { number } = useParams<{ number: string }>();
  const { data, error, disconnected, reload } = useSchool(getReservations, "reservations");
  if (disconnected) return <SchoolConnect head={<BackLink className={s.back} />} onConnected={reload} />;
  if (error) return <LoadFailed title="예약을 불러오지 못했어요" desc={error} />;
  if (!data) return <div className={a.page} inert><h1><Skeleton w="8em" /></h1></div>;
  const found = data.find((r) => r.number === number);
  return found ? children(found, reload) : <Missing title="예약을 찾지 못했어요" />;
}
