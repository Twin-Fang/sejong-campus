import { Button, Switch } from "@mantine/core";
import { useState } from "react";
import { Icon } from "@/components/Icon";
import { NEEDS, PERMISSION_GROUPS, type AdminPermission } from "@/lib/adminPermissions";
import s from "./permissions.module.css";

type Props = { value: AdminPermission[]; onChange: (next: AdminPermission[]) => void };

/** 기능마다 켜고 끄는 권한. 묶음을 펼쳐서 고른다 */
export function PermissionFields({ value, onChange }: Props) {
  const [opened, setOpened] = useState<string[]>([]);
  const fold = (label: string) => setOpened((now) => (now.includes(label) ? now.filter((it) => it !== label) : [...now, label]));

  function toggle(key: AdminPermission, on: boolean) {
    const base = NEEDS[key];
    onChange(on ? [...new Set([...value, key, ...(base ? [base] : [])])] : value.filter((it) => it !== key && NEEDS[it] !== key));
  }
  return PERMISSION_GROUPS.map(({ group, items }) => {
    const keys: AdminPermission[] = items.map((it) => it.key), on = keys.filter((key) => value.includes(key)).length, open = opened.includes(group), full = on === keys.length;
    return (
      <section key={group} className={s.group} aria-label={group}>
        <div className={s.head}>
          <button type="button" className={s.fold} aria-expanded={open} onClick={() => fold(group)}>
            <Icon name="down" size={18} /><strong>{group}</strong><span className={s.count}>{on ? `${keys.length}개 중 ${on}개` : "꺼져 있어요"}</span>
          </button>
          <Button size="compact-md" variant="default" aria-label={`${group} ${full ? "모두 끄기" : "모두 켜기"}`} onClick={() => onChange(full ? value.filter((it) => !keys.includes(it)) : [...new Set([...value, ...keys])])}>{full ? "모두 끄기" : "모두 켜기"}</Button>
        </div>
        {open ? (
          <ul className={s.items}>
            {items.map((it) => (
              <li key={it.key} data-sub={NEEDS[it.key] ? "" : undefined}>
                <label className={s.item}><span><strong>{it.label}</strong><small>{it.desc}</small></span><Switch checked={value.includes(it.key)} onChange={(e) => toggle(it.key, e.currentTarget.checked)} /></label>
              </li>
            ))}
          </ul>
        ) : null}
      </section>
    );
  });
}
