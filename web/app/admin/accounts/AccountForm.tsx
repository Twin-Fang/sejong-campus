"use client";

import { Button, Group, Paper, Select, Stack, Textarea, TextInput } from "@mantine/core";
import { useEffect, useState, type FormEvent } from "react";
import { OfficialLogo, OfficialMark } from "@/components/official/OfficialLogo";
import { adminOfficialApi, type OfficialKind } from "@/lib/api";
import { useAct } from "../clubs/useAct";
import { FilePick } from "../promotions/[id]/FilePick";
import { KINDS } from "./labels";

/** 단체를 만들고 대표 한 명을 정한다. 학생에게 보일 모습을 바로 본다 */
export function AccountForm({ onDone, onClose }: { onDone: (id: string) => void; onClose: () => void }) {
  const { busy, act } = useAct();
  const [kind, setKind] = useState<OfficialKind>("COUNCIL"), [name, setName] = useState(""), [introduction, setIntroduction] = useState(""), [leaderStudentId, setLeader] = useState(""), [logo, setLogo] = useState<{ file: File; url: string } | null>(null);
  // 고른 그림의 미리 보기 주소는 다 쓰면 돌려준다
  useEffect(() => () => { if (logo) URL.revokeObjectURL(logo.url); }, [logo]);
  async function save(e: FormEvent) {
    e.preventDefault();
    await act(async () => onDone((await adminOfficialApi.create({ kind, name: name.trim(), introduction: introduction.trim(), leaderStudentId: leaderStudentId.trim() }, logo?.file ?? null)).id), "단체를 만들었어요");
  }
  return (
    <Group align="start" gap="xl">
      <form onSubmit={(e) => void save(e)} style={{ flex: "1 1 320px", minWidth: 0, maxWidth: 620 }}>
        <Stack>
          <Select label="종류" allowDeselect={false} description="동아리는 동아리 메뉴에서 만들면 저절로 생겨요" inputWrapperOrder={["label", "input", "description", "error"]} data={KINDS} value={kind} onChange={(next) => setKind(next as OfficialKind)} />
          <TextInput label="이름" required maxLength={30} placeholder="예: 시안단과대 학생회" value={name} onChange={(e) => setName(e.target.value)} />
          <Textarea label="소개" maxLength={150} rows={3} placeholder="어떤 일을 하는 단체인지 적어 주세요" description="나중에 운영자가 고칠 수 있어요" inputWrapperOrder={["label", "input", "description", "error"]} value={introduction} onChange={(e) => setIntroduction(e.target.value)} />
          <Group><FilePick label={logo ? "로고 바꾸기" : "로고 고르기"} busy={false} onPick={async ([file]) => setLogo({ file, url: URL.createObjectURL(file) })} /><span>정사각형 이미지예요. 동그랗게 잘라 보여요</span></Group>
          <TextInput label="대표의 학번" required inputMode="numeric" maxLength={20} description="세종캠퍼스에 가입한 학생이어야 해요. 대표가 다른 운영자를 넣고 빼요" inputWrapperOrder={["label", "input", "description", "error"]} value={leaderStudentId} onChange={(e) => setLeader(e.target.value)} />
          <Group><Button type="submit" loading={busy} disabled={!name.trim() || !leaderStudentId.trim()}>단체 만들기</Button><Button variant="default" onClick={onClose}>닫기</Button></Group>
        </Stack>
      </form>
      <Paper withBorder p="lg" style={{ flex: "0 1 320px" }}>
        <h3 style={{ margin: "0 0 12px" }}>학생에게 이렇게 보여요</h3>
        <Group wrap="nowrap"><OfficialLogo name={name.trim() || "단"} url={logo?.url ?? null} size={64} /><div style={{ minWidth: 0, overflowWrap: "anywhere" }}><strong>{name.trim() || "단체 이름"} <OfficialMark /></strong><p style={{ margin: 0 }}>{kind === "OTHER" ? "단체" : "학생회"} · 팔로워 0명</p></div></Group>
      </Paper>
    </Group>
  );
}
