import { LoadFailed, Missing } from "@/components/state/AppStates";
import { ApiError } from "@/lib/api";
import { reasonOf } from "@/lib/community";

/** 부원과 운영진 화면을 못 불러왔다. what은 "공지를"처럼 적는다. 지워졌으면 찾지 못했다고, 아니면 서버가 알려 준 까닭을 보인다 */
export const ClubFailed = ({ failure, what }: { failure: unknown; what: string }) =>
  failure instanceof ApiError && (failure.status === 404 || failure.status === 400) ? <Missing title={`${what} 찾지 못했어요`} /> : <LoadFailed title={`${what} 불러오지 못했어요`} desc={reasonOf(failure)} />;
