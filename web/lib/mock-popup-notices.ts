// 팝업 공지 API의 고정 응답. 새로 고치면 처음으로 돌아간다.
import type { AdminPopupNotice, PopupNoticeInput } from "./api";
import { fail, getAdminMe, wait } from "./mock-admin";

let notices: AdminPopupNotice[] = [];

export async function getAdminPopupNotices(): Promise<AdminPopupNotice[]> {
  await getAdminMe();
  return wait(notices);
}

export async function saveAdminPopupNotice(id: string | null, input: PopupNoticeInput): Promise<void> {
  await getAdminMe();
  if (input.endsAt <= input.startsAt) fail(400, "INVALID_REQUEST", "끝나는 때는 시작보다 뒤여야 해요.");
  notices = id
    ? notices.map((it) => (it.id === id ? { ...input, id } : it))
    : [{ ...input, id: `p${notices.length + 1}` }, ...notices];
  await wait(undefined);
}
