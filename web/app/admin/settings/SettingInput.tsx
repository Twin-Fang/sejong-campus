import { Autocomplete, Combobox, NumberInput, PasswordInput, SegmentedControl, Select, Switch, TextInput } from "@mantine/core";
import type { Setting } from "@/lib/api";
import { settingValue } from "./settingValue";

const FEW = 4; // 이보다 많은 선택지는 펼치지 않고 드롭다운으로 고른다

/** 설정 이름은 모르고 type만 보고 입력 칸을 그린다. 긴 글(LONG_TEXT)은 PromptEditor가 맡는다. */
export function SettingInput({ setting, value, onChange }: { setting: Setting; value: string; onChange: (next: string) => void }) {
  const { type, label, options, min, max, configured } = setting;
  const common = { "aria-label": label, value };
  if (type === "BOOLEAN") {
    return <Switch size="md" aria-label={label} label={settingValue({ type, value })} checked={value === "true"} onChange={(e) => onChange(String(e.currentTarget.checked))} />;
  }
  if (type === "SELECT") {
    return options.length > 1 && options.length <= FEW
      ? <SegmentedControl {...common} data={options} onChange={onChange} />
      : <Select {...common} data={options} searchable allowDeselect={false} maxDropdownHeight={320} nothingFoundMessage="다른 이름으로 검색해 보세요" onChange={(next) => next && onChange(next)} />;
  }
  if (type === "NUMBER") return <NumberInput {...common} min={min ?? undefined} max={max ?? undefined} allowDecimal={false} clampBehavior="none" onChange={(next) => onChange(String(next))} />;
  if (type === "SECRET") {
    return <PasswordInput {...common} autoComplete="new-password" placeholder={configured ? "새 값으로 바꾸려면 적어 주세요" : "값을 적어 주세요"} onChange={(e) => onChange(e.currentTarget.value)} />;
  }
  if (options.length) {
    // 이미 고른 이름이 적혀 있을 때는 걸러 내지 않고 모두 보여 준다
    return (
      <Autocomplete {...common} data={options} onChange={onChange} rightSection={<Combobox.Chevron />} rightSectionPointerEvents="none"
        filter={({ options: all, search }) => (options.includes(search) ? all : all.filter((o) => "value" in o && o.value.toLowerCase().includes(search.trim().toLowerCase())))} />
    );
  }
  return <TextInput {...common} autoComplete="off" onChange={(e) => onChange(e.currentTarget.value)} />;
}
