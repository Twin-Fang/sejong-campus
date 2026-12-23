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
