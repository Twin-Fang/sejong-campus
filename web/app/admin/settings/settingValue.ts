import type { Setting } from "@/lib/api";

/** 켜고 끄는 값은 true/false 대신 말로 보여 준다. */
export const settingValue = ({ type, value }: Pick<Setting, "type" | "value">) =>
  type === "BOOLEAN" ? (value === "true" ? "켜짐" : "꺼짐") : value;
