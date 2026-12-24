// 관리자 로그 화면의 고정 응답.
import type { LogContent, LogFile } from "./api";
import { wait } from "./mock-admin";

export const getLogFiles = () => wait<LogFile[]>([{ date: "2026-12-25", size: 18_240 }, { date: "2026-12-24", size: 1_204_880 }]);
export const getLogContent = (date: string) => wait<LogContent>({ text: `${date}T09:00:01.120+09:00  INFO 1 --- [main] SejongCampusApplication : Started\n${date}T09:12:44.031+09:00  WARN 1 --- [exec-3] GlobalExceptionHandler : 요청 처리 실패: PORTAL_UNAVAILABLE\n`, truncated: date === "2026-12-24" });
