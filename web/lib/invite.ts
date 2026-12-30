import type { Invite } from "./api";

// 초대 링크로 와서 가입하는 동안 코드를 들고 있는다. 로그인 화면을 새로 고쳐도 남고, 창을 닫으면 사라진다
const KEY = "sejong-invite-code";
export function keepInviteCode(code: string | null) {
  try {
    if (code) sessionStorage.setItem(KEY, code);
    else sessionStorage.removeItem(KEY);
  } catch { /* 저장을 막은 브라우저에서는 가입할 때 직접 적는다 */ }
}
export function getInviteCode(): string {
  try { return sessionStorage.getItem(KEY) ?? ""; } catch { return ""; }
}

const number = (n: number) => n.toLocaleString("ko-KR");
/** 누가 얼마를 받는지. 관리자가 0으로 정한 쪽은 말하지 않는다. 앱의 invite_labels.dart와 같은 말을 쓴다 */
export function inviteAbout({ inviterAmount: mine, inviteeAmount: friends }: Pick<Invite, "inviterAmount" | "inviteeAmount">): string {
  if (mine && friends) return mine === friends ? `친구가 처음 가입하면 둘 다 ${number(mine)}크레딧을 바로 받아요.` : `친구가 처음 가입하면 친구는 ${number(friends)}크레딧, 나는 ${number(mine)}크레딧을 바로 받아요.`;
  if (mine) return `친구가 처음 가입하면 내가 ${number(mine)}크레딧을 바로 받아요.`;
  if (friends) return `친구가 처음 가입하면 친구가 ${number(friends)}크레딧을 바로 받아요.`;
  return "친구에게 세종캠퍼스를 알려 주세요.";
}
