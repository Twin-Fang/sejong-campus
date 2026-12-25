import { Button } from "@/components/Button";
import s from "./community.module.css";

/** 한 구역만 받지 못했을 때 그 자리에 보인다. */
export const Failed = ({ message, onRetry }: { message: string; onRetry: () => void }) => <div className={s.none} role="alert"><p>{message}</p><Button onClick={onRetry}>다시 시도하기</Button></div>;
