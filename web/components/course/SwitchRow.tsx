import chat from "@/components/chat/chat.module.css";
import f from "@/components/friend/friend.module.css";

/** 켜고 끄는 한 줄 */
export const SwitchRow = ({ label, about, on, disabled, onChange }: { label: string; about?: string; on: boolean; disabled?: boolean; onChange: (on: boolean) => void }) => (
  <button type="button" className={f.setting} role="switch" aria-checked={on} disabled={disabled} onClick={() => onChange(!on)}><span>{label}{about ? <small>{about}</small> : null}</span><i className={chat.switch} aria-hidden="true" /></button>
);
