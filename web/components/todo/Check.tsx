import { Icon } from "@/components/Icon";
import s from "./todo.module.css";

/** 분류 색의 네모. 했으면 색을 채우고 체크를 그린다 */
export const Box = ({ done, tone }: { done: boolean; tone: number }) => <i className={s.box} data-tone={tone} data-done={done ? "" : undefined} aria-hidden="true">{done ? <Icon name="check" size={17} /> : null}</i>;

/** 눌러서 체크하는 네모 */
export const Check = ({ label, done, tone, onToggle }: { label: string; done: boolean; tone: number; onToggle: () => void }) => (
  <button type="button" role="checkbox" aria-checked={done} aria-label={label} className={s.check} onClick={onToggle}><Box done={done} tone={tone} /></button>
);

export const Dot = ({ tone }: { tone: number }) => <i className={s.dot} data-tone={tone} aria-hidden="true" />;
