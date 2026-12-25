import { Badge } from "@mantine/core";
import { fullTime } from "./format";

/** 학생이 지웠다는 표시와 지운 때 */
export const Deleted = ({ at }: { at: string }) => <><Badge color="gray">지웠어요</Badge> {fullTime(at)}</>;
