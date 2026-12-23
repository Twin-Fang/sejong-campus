"use client";

import { useParams } from "next/navigation";
import type { ReactNode } from "react";
import a from "@/app/(app)/account.module.css";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { Skeleton } from "@/components/Skeleton";
import { getReservations, type Reservation } from "@/lib/api";
import { SchoolConnect } from "./SchoolConnect";
import { useSchool } from "./useSchool";

/** 주소의 신청번호에 맞는 내 예약을 읽어 그린다. */
export function OneReservation({ children }: { children: (reservation: Reservation) => ReactNode }) {
  const { number } = useParams<{ number: string }>();
  const { data, error, disconnected, reload } = useSchool(getReservations, "reservations");
  if (disconnected) return <SchoolConnect onConnected={reload} />;
  if (error) return <LoadFailed title="예약을 불러오지 못했어요" desc={error} />;
  if (!data) return <div className={a.page} inert><h1><Skeleton w="8em" /></h1></div>;
  const found = data.find((r) => r.number === number);
  return found ? children(found) : <Missing title="예약을 찾지 못했어요" />;
}
