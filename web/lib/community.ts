import { ApiError, type AuthorDisplay, type Board, type BoardSpace, type Me, type ReportReason } from "./api";
import { LAB_BOARD_ID, RECRUITS } from "./labpost";
import { GATHER, GATHER_BOARD_ID } from "./gather";
import { MARKET_BOARD_ID } from "./market";
import { toastError } from "./toast";

/** 따로 만든 화면이 있는 게시판. 글을 읽고 쓰는 곳이 커뮤니티가 아니라 이 주소다 */
export const BOARD_HOMES: Record<string, string | undefined> = { [MARKET_BOARD_ID]: "/market", [GATHER_BOARD_ID]: GATHER, [LAB_BOARD_ID]: RECRUITS };

export const SPACES: { value: BoardSpace; label: string }[] = [
  { value: "UNIVERSITY", label: "대학" }, { value: "GRADUATE", label: "대학원" }, { value: "FRESHMAN", label: "새내기" },
];
/** 공간 안에서 보일 게시판의 이름 */
export const topicOf = (board: Pick<Board, "name" | "topic">) => board.topic ?? board.name;
/** 커뮤니티의 글쓰기 화면에서 고를 수 있는 게시판인지 */
export const canWrite = (board: Board) => board.writable && !BOARD_HOMES[board.id];

/** 글을 읽는 주소 */
export const postHref = ({ id, boardId }: { id: string; boardId: string }) => `${BOARD_HOMES[boardId] ?? "/community"}/${id}`;

export const DISPLAYS: { value: AuthorDisplay; label: string }[] = [
  { value: "ANONYMOUS", label: "익명" }, { value: "PARTIAL", label: "반익명" }, { value: "FULL", label: "이름 공개" },
];
export const REASONS: { value: ReportReason; label: string }[] = [
  { value: "ABUSE", label: "욕설이나 비방이에요" }, { value: "SPAM", label: "광고나 도배예요" }, { value: "PRIVACY", label: "개인정보가 들어 있어요" },
  { value: "SEXUAL", label: "음란하거나 불쾌해요" }, { value: "PROHIBITED_TRADE", label: "금지된 거래예요" }, { value: "OTHER", label: "다른 이유가 있어요" },
];

/** 올리기 전에 보여 주는 내 이름. 실제로 올린 글의 이름은 서버가 만든다 */
export function myLabel(me: Me, display: AuthorDisplay): string {
  const name = display === "ANONYMOUS" ? "익명" : display === "FULL" ? me.name : `${[...me.name][0]}**`;
  return [me.admissionYear && `${me.admissionYear}학번`, me.major, name].filter(Boolean).join(" ");
}

/** 서버는 댓글의 이름 표시를 따로 주지 않아 이름으로 안다. "22학번 컴퓨터공학과 익명 3"처럼 끝난다 */
export const isAnonymous = (author: string | null) => /(^| )익명( \d+)?$/.test(author ?? "");

/** 올린 때: "방금", "5분 전", "3시간 전", "12월 20일" */
export function ago(iso: string, now = Date.now()): string {
  const minutes = Math.floor((now - Date.parse(iso)) / 60_000);
  if (minutes < 1) return "방금";
  if (minutes < 60) return `${minutes}분 전`;
  if (minutes < 1440) return `${Math.floor(minutes / 60)}시간 전`;
  return new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", month: "long", day: "numeric" }).format(new Date(iso));
}
/** "12분 전에 올렸어요", "방금 올렸어요" */
export const didAgo = (iso: string, did: string) => { const when = ago(iso); return `${when}${when === "방금" ? "" : "에"} ${did}`; };

export const reasonOf = (err: unknown) => (err instanceof ApiError ? err.message : "잠시 뒤 다시 시도해 주세요.");
/** 요청이 실패하면 서버가 알려 준 까닭을 띄운다. 성공했는지를 돌려준다 */
export async function attempt(action: () => Promise<unknown>): Promise<boolean> {
  try {
    await action();
    return true;
  } catch (err) {
    toastError(reasonOf(err));
    return false;
  }
}
