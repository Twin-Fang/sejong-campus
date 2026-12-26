"use client";

import { Button, Group, Stack, Table } from "@mantine/core";
import { useState } from "react";
import { BannerFace, bannerProps } from "@/components/banner/Banner";
import { getAdminBanners, takeDownBanner, type AdminBanner } from "@/lib/api";
import { seoulDate } from "@/lib/when";
import { useAct } from "../clubs/useAct";
import { useLoad } from "../useLoad";
import { BannerForm } from "./BannerForm";
import { PLACES } from "./places";

const count = (n: number) => n.toLocaleString("ko-KR");
const dot = (date: string) => date.replaceAll("-", ".");
function stateOf({ takenDownAt, startsOn, endsOn }: AdminBanner) {
  const today = seoulDate(new Date().toISOString());
  return takenDownAt ? "내렸어요" : today < startsOn ? "시작 전이에요" : today > endsOn ? "끝났어요" : "보이고 있어요";
}

/** 홈과 이벤트 페이지에 거는 우리 배너 */
export default function BannersPage() {
  const { data, error, reload } = useLoad(getAdminBanners), { act, ask, dialog } = useAct(), [creating, setCreating] = useState(false);
  if (creating) return <BannerForm onClose={() => setCreating(false)} onDone={() => { setCreating(false); void reload(); }} />;
  return (
    <Stack>
      <p>홈과 이벤트 페이지에 거는 배너예요. 걸린 배너가 없으면 학생 화면에 빈자리도 남지 않아요. 누가 봤는지는 남기지 않아요.</p>
      <Group><Button onClick={() => setCreating(true)}>배너 만들기</Button></Group>
      {error ? <div role="alert"><p>{error}</p><Button variant="default" onClick={() => void reload()}>다시 시도하기</Button></div>
        : !data ? <p role="status">불러오고 있어요</p>
        : !data.length ? <p>첫 배너를 만들어 보세요</p>
        : (
          <Table.ScrollContainer minWidth={960}>
            <Table verticalSpacing="sm" horizontalSpacing="lg" withTableBorder>
              <Table.Thead><Table.Tr><Table.Th>배너</Table.Th><Table.Th>자리</Table.Th><Table.Th>기간</Table.Th><Table.Th>상태</Table.Th><Table.Th>보인 횟수</Table.Th><Table.Th>누른 횟수</Table.Th><Table.Th aria-label="할 일" /></Table.Tr></Table.Thead>
              <Table.Tbody>
                {data.map((it) => {
                  const state = stateOf(it), { banner, impressionCount, clickCount } = it;
                  return (
                    <Table.Tr key={banner.id}>
                      <Table.Td><div style={{ width: 360 }}><div {...bannerProps(banner)}><BannerFace banner={banner} /></div></div></Table.Td>
                      <Table.Td>{it.places.map((place) => PLACES[place]).join(", ")}</Table.Td>
                      <Table.Td style={{ whiteSpace: "nowrap" }}>{dot(it.startsOn)}<br />~ {dot(it.endsOn)}</Table.Td>
                      <Table.Td>{state}</Table.Td>
                      <Table.Td>{count(impressionCount)}</Table.Td>
                      <Table.Td>{count(clickCount)}{impressionCount ? <><br />{(clickCount / impressionCount * 100).toFixed(1)}%</> : null}</Table.Td>
                      <Table.Td>{it.takenDownAt || state === "끝났어요" ? null : <Button variant="default" size="xs" onClick={() => ask({ title: "배너를 내릴까요?", desc: "학생 화면에서 바로 사라지고 다시 걸 수 없어요. 지금까지 센 횟수는 그대로 남아요.", label: "내리기", run: async () => { await act(() => takeDownBanner(banner.id), "배너를 내렸어요"); await reload(); } })}>내리기</Button>}</Table.Td>
                    </Table.Tr>
                  );
                })}
              </Table.Tbody>
            </Table>
          </Table.ScrollContainer>
        )}
      {dialog}
    </Stack>
  );
}
