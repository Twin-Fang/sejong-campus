"use client";

import { useCallback, type ReactNode } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError, getOfficial, type OfficialProfile } from "@/lib/api";
import { useLoad } from "@/lib/useLoad";
import s from "./official.module.css";

/** 단체를 받아서 보인다. 멈췄거나 차단한 계정과 없는 계정은 서버가 구분해 알려 주지 않는다 */
export function OfficialGate({ id, children }: { id: string; children: (account: OfficialProfile, reload: () => void) => ReactNode }) {
  const { value, error, failure, retry } = useLoad(useCallback(() => getOfficial(id), [id]));
  if (failure instanceof ApiError && (failure.status === 404 || failure.status === 400)) return <Missing title="지금은 볼 수 없는 계정이에요" />;
  if (error) return <LoadFailed title="계정을 불러오지 못했어요" desc={error} />;
  if (!value) return <div className={s.profile}><div className={s.top}><BackLink className={`${c.back} hit`} /></div><Waiting><Skeleton w="112px" h="112px" radius="full" /><h1><Skeleton w="5em" /></h1></Waiting></div>;
  return children(value, retry);
}
