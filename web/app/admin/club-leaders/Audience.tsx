import { MultiSelect, Radio, Stack } from "@mantine/core";
import { useEffect, useState } from "react";
import { clubLeaderApi, getClubs, type ClubAudience, type ClubAudienceCount } from "@/lib/api";
import s from "../members/members.module.css";
import { useLoad } from "../useLoad";

export const EVERYONE: ClubAudience = { presidentOnly: false, clubIds: null };
/** "모든 동아리의 회장과 부회장" */
export const audienceLabel = ({ clubs, presidentOnly }: { clubs: string[] | null; presidentOnly: boolean }) => `${clubs?.join(", ") ?? "모든 동아리"} · ${presidentOnly ? "회장만" : "회장과 부회장"}`;

/** 고른 회장단이 몇 곳, 몇 명인지. 세는 중이거나 고르지 않았으면 null이다 */
export function useAudienceCount(audience: ClubAudience) {
  const [counted, setCounted] = useState<{ audience: ClubAudience; count: ClubAudienceCount } | null>(null);
  useEffect(() => {
    let alive = true;
    if (audience.clubIds?.length !== 0) clubLeaderApi.count(audience).then((count) => { if (alive) setCounted({ audience, count }); }, () => {});
    return () => { alive = false; };
  }, [audience]);
  return counted?.audience === audience ? counted.count : null;
}

/** 어느 동아리의 누구인지 고르고, 몇 명인지 보인다 */
export function Audience({ value, count, onChange }: { value: ClubAudience; count: ClubAudienceCount | null; onChange: (next: ClubAudience) => void }) {
  const { data: clubs, error } = useLoad(getClubs);
  return (
    <Stack gap="md">
      <Radio.Group label="받는 사람" value={value.presidentOnly ? "PRESIDENT" : "ALL"} onChange={(next) => onChange({ ...value, presidentOnly: next === "PRESIDENT" })}>
        <Stack gap="xs" mt={6}><Radio value="ALL" label="회장과 부회장" /><Radio value="PRESIDENT" label="회장만" /></Stack>
      </Radio.Group>
      <Radio.Group label="동아리" value={value.clubIds ? "PICK" : "ALL"} onChange={(next) => onChange({ ...value, clubIds: next === "PICK" ? [] : null })}>
        <Stack gap="xs" mt={6}><Radio value="ALL" label="모든 동아리" /><Radio value="PICK" label="동아리 고르기" /></Stack>
      </Radio.Group>
      {value.clubIds ? <MultiSelect aria-label="동아리 고르기" placeholder="동아리 이름" searchable hidePickedOptions nothingFoundMessage="다른 이름으로 찾아보세요" error={error || undefined} data={clubs?.map((it) => ({ value: it.id, label: it.name })) ?? []} value={value.clubIds} onChange={(clubIds) => onChange({ ...value, clubIds })} /> : null}
      <p role="status" className={s.meta}>{value.clubIds?.length === 0 ? "동아리를 골라 주세요." : !count ? "몇 명인지 세고 있어요." : count.memberCount ? `동아리 ${count.clubCount}곳의 회장단 ${count.memberCount}명이에요.${count.emptyClubCount ? ` ${count.emptyClubCount}곳에는 받을 사람이 아직 없어요.` : ""}` : "아직 받을 사람이 없어요. 다른 동아리를 골라 주세요."}</p>
    </Stack>
  );
}
