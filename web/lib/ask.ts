import type { SearchResponse } from "./api";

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
const DRAFTED = "question-draft";
export const setDraftQuestion = (question: string) => { draft = question; dispatchEvent(new Event(DRAFTED)); };
/** 질문 화면을 보고 있을 때 전체 메뉴에서 글을 넘기면 알린다. 화면이 새로 열리지 않아서다 */
export function onDraftQuestion(changed: () => void) {
  addEventListener(DRAFTED, changed);
  return () => removeEventListener(DRAFTED, changed);
}
export const clearDraftQuestion = () => { draft = null; };

/** 물어보고 아직 화면에 보여 주지 못한 질문. 답을 만드는 동안 다른 화면에 다녀와도 다시 묻지 않고 이어서 기다린다. */
export type Asked = { id: number; memberId: string; question: string; answer: Promise<SearchResponse> };
let asked: Asked | null = null;
let nextId = 1;
export const nextQuestionId = () => nextId++;
export const setAsked = (next: Asked) => { asked = next; };
/** 다른 학생이 로그인했으면 주지 않는다 */
export const getAsked = (memberId: string) => (asked?.memberId === memberId ? asked : null);
export const clearAsked = (id: number) => { if (asked?.id === id) asked = null; };
