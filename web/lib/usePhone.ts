import { useSyncExternalStore } from "react";

const QUERY = "(max-width: 760px)";
const subscribe = (onChange: () => void) => {
  const query = matchMedia(QUERY);
  query.addEventListener("change", onChange);
  return () => query.removeEventListener("change", onChange);
};

/** 휴대폰 폭인지. 모양만 다른 것은 CSS로 하고, 들어 있는 것이 다를 때만 쓴다 */
export const usePhone = () => useSyncExternalStore(subscribe, () => matchMedia(QUERY).matches, () => false);
