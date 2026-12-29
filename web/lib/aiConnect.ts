import { QUIZZES } from "./quiz";

/** 연결을 허용하는 화면. 서버의 McpAddress와 같다 */
export const AI_CONNECT = "/ai/connect";
export const AI_GUIDE = "/me#ai";
/** AI가 준 초안의 주소에 붙는 from 값. 서버의 McpAddress와 같다 */
export const AI_SOURCE = "ai";
export const isFromAi = (url: string) => url.startsWith(`${QUIZZES}/`) && new URLSearchParams(url.split("?")[1]).get("from") === AI_SOURCE;

const LOCAL_HOSTS = ["localhost", "127.0.0.1"], KNOWN_HOSTS = ["claude.ai", "claude.com", "chatgpt.com"];
export const isLocalHost = (host: string) => LOCAL_HOSTS.includes(host) || host === "[::1]";
/** 앱의 이름은 누구나 지어낼 수 있어, 이 주소가 아니면 학생에게 한 번 더 확인하게 한다 */
export const isKnownHost = (host: string) => KNOWN_HOSTS.includes(host);

/** 허용한 뒤 옮겨도 되는 주소인지. javascript:처럼 화면에서 실행되는 주소를 막는다 */
export function isSafeRedirect(url: string): boolean {
  const { protocol, hostname } = new URL(url);
  return protocol === "https:" || (protocol === "http:" && LOCAL_HOSTS.includes(hostname));
}
