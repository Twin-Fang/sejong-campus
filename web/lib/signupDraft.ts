// 로그인 응답으로 받은 동의 표. 화면 상태(메모리)에만 두고 주소나 localStorage에는 넣지 않는다.
// 새로 고치면 사라지고, 그러면 온보딩은 로그인으로 돌아간다.
export type SignupDraft = { ticket: string; items: string[] };
let draft: SignupDraft | null = null;
export const setSignupDraft = (next: SignupDraft | null) => { draft = next; };
export const getSignupDraft = () => draft;
