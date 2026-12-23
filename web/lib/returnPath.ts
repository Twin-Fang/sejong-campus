import { hasPendingQuestion } from "./ask";

// 로그인하면 돌아갈 화면. MeGate가 지금 보는 화면을 적어 둔다.
// 주소 파라미터로 받으면 남이 만든 링크로 다른 사이트에 보낼 수 있어서 화면 상태(메모리)에만 둔다. 로그인 화면을 새로 고치면 홈으로 간다.
let path = "/";
export const setReturnPath = (next: string) => { path = next; };
/** 홈에서 묻다가 로그인하러 왔으면 답 화면, 아니면 로그인하기 전에 보던 화면. */
export const getReturnPath = () => (path === "/" && hasPendingQuestion() ? "/search" : path);
