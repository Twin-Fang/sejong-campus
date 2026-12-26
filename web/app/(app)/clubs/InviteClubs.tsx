import { useState } from "react";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Sheet } from "@/components/community/Sheet";
import { getClubs } from "@/lib/api";
import { searchMatcher } from "@/lib/searchText";
import { useLoad } from "@/lib/useLoad";
import s from "./clubs.module.css";

const MAX = 6;

/** 행사에 초대할 동아리를 검색해서 고른다. 고른 곳은 검색어가 바뀌어도 위에 남는다 */
export function InviteClubs({ hostId, invited, busy, onInvite, onClose }: { hostId: string; invited: string[]; busy: boolean; onInvite: (clubIds: string[]) => Promise<void>; onClose: () => void }) {
  const { value: clubs, error } = useLoad(getClubs), [query, setQuery] = useState(""), [picked, setPicked] = useState<string[]>([]), matches = searchMatcher(query);
  const open = clubs?.filter((it) => it.id !== hostId && !invited.includes(it.id)) ?? [], found = open.filter((it) => !picked.includes(it.id) && matches(it.name, it.activity));
  const shown = [...open.filter((it) => picked.includes(it.id)), ...found.slice(0, MAX)];
  return (
    <Sheet title="어떤 동아리와 함께할까요?" onClose={onClose} action={<Button variant="danger" disabled={busy || !picked.length} onClick={() => void onInvite(picked)}>{picked.length ? `${picked.length}곳 초대하기` : "초대하기"}</Button>}
      form={(
        <>
          <div className={c.search}><input type="search" aria-label="동아리 검색" placeholder="동아리 이름이나 하는 일" value={query} onChange={(e) => setQuery(e.target.value)} /></div>
          <div className={s.options} role="group" aria-label="초대할 동아리">
            {shown.map((it) => <label key={it.id} className={s.option}><input type="checkbox" checked={picked.includes(it.id)} onChange={(e) => setPicked(e.target.checked ? [...picked, it.id] : picked.filter((id) => id !== it.id))} /><span>{it.name}<small>{it.activity}</small></span></label>)}
          </div>
          {error ? <p className={s.note} role="alert">동아리를 불러오지 못했어요. {error}</p> : clubs && !open.some((it) => matches(it.name, it.activity)) ? <p className={s.note}>맞는 동아리를 찾지 못했어요. 다른 낱말로 찾아보세요.</p> : found.length > MAX ? <p className={s.note}>이름을 적으면 다른 동아리도 찾을 수 있어요.</p> : null}
        </>
      )} />
  );
}
