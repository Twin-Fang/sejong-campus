import { Checkbox, Group, Select, TextInput } from "@mantine/core";
import type { AdminShopInput, Shop, ShopArea, ShopKind } from "@/lib/api";
import { KINDS } from "@/lib/shop";

export const EMPTY: AdminShopInput = { name: "", kind: "MEAL", areaId: null, address: "", opensAt: null, closesAt: null, ad: false };
export const toFields = ({ name, kind, areaId, address, opensAt, closesAt, ad }: Shop): AdminShopInput => ({ name, kind, areaId, address, opensAt: opensAt?.slice(0, 5) ?? null, closesAt: closesAt?.slice(0, 5) ?? null, ad });
export const isReady = ({ name, address, opensAt, closesAt }: AdminShopInput) => !!name.trim() && !!address.trim() && !opensAt === !closesAt;

/** 가게를 넣고 고칠 때의 칸 */
export function ShopFields({ value, areas, onChange }: { value: AdminShopInput; areas: ShopArea[]; onChange: (value: AdminShopInput) => void }) {
  const set = (next: Partial<AdminShopInput>) => onChange({ ...value, ...next });
  return (
    <>
      <TextInput label="이름" maxLength={60} value={value.name} onChange={(e) => set({ name: e.target.value })} />
      <Group grow align="start">
        <Select label="종류" description="술집은 학생이 골라야 보여요" allowDeselect={false} data={KINDS.map(({ value: kind, label }) => ({ value: kind, label }))} value={value.kind} onChange={(kind) => set({ kind: kind as ShopKind })} />
        <Select label="구역" description="모르면 비워 두세요" clearable data={areas.filter((it) => !it.hidden || it.id === value.areaId).map(({ id, name }) => ({ value: id, label: name }))} value={value.areaId} onChange={(areaId) => set({ areaId })} />
      </Group>
      <TextInput label="있는 곳" maxLength={120} value={value.address} onChange={(e) => set({ address: e.target.value })} />
      <Group grow align="start">
        <TextInput label="여는 시각" type="time" value={value.opensAt ?? ""} onChange={(e) => set({ opensAt: e.target.value || null })} />
        <TextInput label="닫는 시각" type="time" value={value.closesAt ?? ""} error={!value.opensAt !== !value.closesAt ? "두 시각을 함께 적거나 모두 비워 주세요" : null} onChange={(e) => set({ closesAt: e.target.value || null })} />
      </Group>
      <Checkbox label="돈을 받고 올린 가게예요" description="학생 화면에 광고라고 붙여요" checked={value.ad} onChange={(e) => set({ ad: e.target.checked })} />
    </>
  );
}
