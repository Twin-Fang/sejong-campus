// 홈에서 묻고 답 화면으로 넘어갈 때의 질문. 화면 상태(메모리)에만 두고 주소나 저장소에는 넣지 않는다.
let pending: string | null = null;
export const setPendingQuestion = (question: string) => { pending = question; };
export const hasPendingQuestion = () => pending !== null;
/** 한 번 꺼내면 비워진다. */
export function takePendingQuestion(): string | null {
  const question = pending;
  pending = null;
  return question;
}

// 질문 화면을 열 때 칸에 채워 둘 글. 질문 횟수를 쓰므로 바로 묻지 않고, 학생이 보고 보낸다.
let draft: string | null = null;
export const getDraftQuestion = () => draft ?? "";
export const setDraftQuestion = (question: string) => { draft = question; };
export const clearDraftQuestion = () => { draft = null; };
