import { createContext } from "react";

/** 대화에서 보내거나 읽으면 옆의 목록을 다시 받는다 */
export const RefreshList = createContext<() => Promise<unknown>>(async () => {});
