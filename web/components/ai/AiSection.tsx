"use client";

import { useState, type ReactNode } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { Icon } from "@/components/Icon";
import { MenuIcon } from "@/components/MenuIcon";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { AI_CONNECT_ADDRESS, deleteAiConnection, getAiConnections, type AiConnection } from "@/lib/api";
import { isLocalHost } from "@/lib/aiConnect";
import { attempt, didAgo } from "@/lib/community";
import { didOn } from "@/lib/quiz";
import { toast, toastError } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import s from "./ai.module.css";

type Step = { title: string; desc?: ReactNode };
const ALLOW = "세종캠퍼스가 열리면 할 수 있는 일을 확인하고 허용해 주세요.";
// 메뉴 이름은 2026-12-30에 두 회사의 공식 문서에서 옮겼다
const APPS: { name: string; about: string; steps: Step[] }[] = [
  { name: "Claude", about: "무료 요금제에서는 직접 더하는 연결을 1개까지 쓸 수 있어요. Team과 Enterprise에서는 관리하는 사람이 먼저 더해야 해요.", steps: [
    { title: "Claude에서 새 연결을 더해요", desc: <>커넥터 화면에서 Add, Add custom connector를 차례로 눌러요. <a href="https://claude.ai/customize/connectors" target="_blank" rel="noreferrer">Claude 커넥터 화면 열기</a></> },
    { title: "복사한 주소를 넣어요", desc: "Continue와 Add를 차례로 눌러요." },
    { title: "Connect를 누르고 허용해요", desc: ALLOW },
  ] },
  { name: "ChatGPT", about: "컴퓨터의 ChatGPT 웹에서 연결해요. 요금제에 따라 연결할 수 없을 수 있어요.", steps: [
    { title: "ChatGPT 웹에서 새 연결을 더해요", desc: "Plugins에서 +를 누르고 Add custom MCP server를 골라요." },
    { title: "이름과 주소를 넣어요", desc: "이름은 세종캠퍼스, Connection에는 복사한 주소를 넣어요. 안내를 읽고 Create as a plugin을 눌러요." },
    { title: "세종캠퍼스에서 허용해요", desc: "대화할 때는 @를 적고 세종캠퍼스를 골라요." },
  ] },
  { name: "다른 앱", about: "주소로 MCP 서버를 더할 수 있는 앱에서 쓸 수 있어요.", steps: [
    { title: "쓰는 앱에서 새 연결을 더해요", desc: "설정에서 MCP 서버를 더하는 곳을 찾아 주소를 넣어요." },
    { title: "세종캠퍼스에서 허용해요", desc: ALLOW },
  ] },
];
// 새 기능의 도구를 더하면 여기에 묶음을 하나 더한다
const EXAMPLES = [{ icon: "quiz", name: "퀴즈", about: "초안을 만들고 내 퀴즈를 고쳐요", says: ["강의 자료로 객관식 10문제를 만들어 세종캠퍼스에 넣어 줘", "세종캠퍼스에 있는 내 퀴즈에 해설을 더해 줘"] }] as const;

async function copy(text: string, done: string) {
  try {
    await navigator.clipboard.writeText(text);
    toast(done);
  } catch {
    toastError("복사하지 못했어요. 글을 길게 눌러 복사해 주세요.");
  }
}

function Guide() {
  const [app, setApp] = useState(APPS[0]);
  return (
    <>
      <div className={s.tabs} role="group" aria-label="쓰는 AI">{APPS.map((it) => <button key={it.name} type="button" aria-pressed={it === app} onClick={() => setApp(it)}>{it.name}</button>)}</div>
      <p className={s.note}>{app.about}</p>
      <ol className={s.steps}>
        <li><div><strong>연결 주소를 복사해요</strong><p className={s.address}><code>{AI_CONNECT_ADDRESS}</code><Button variant="danger" onClick={() => void copy(AI_CONNECT_ADDRESS, "연결 주소를 복사했어요")}>복사하기</Button></p></div></li>
        {app.steps.map(({ title, desc }) => <li key={title}><div><strong>{title}</strong><p>{desc}</p></div></li>)}
      </ol>
    </>
  );
}

function Connections({ rows, onAsk }: { rows: AiConnection[]; onAsk: (row: AiConnection) => void }) {
  return (
    <>
      <ul className={s.rows}>
        {rows.map((it) => (
          <li key={it.id}>
            <div><strong>{it.clientName}</strong> <span>{isLocalHost(it.host) ? "컴퓨터에서 실행한 앱" : it.host}</span><small>{it.lastUsedAt ? didAgo(it.lastUsedAt, "썼어요") : "아직 쓴 적이 없어요"} · {didOn(it.createdAt, "연결했어요")}</small></div>
            <Button aria-label={`${it.clientName} 연결 끊기`} onClick={() => onAsk(it)}>끊기</Button>
          </li>
        ))}
      </ul>
      <p className={s.note}>30일 동안 쓰지 않은 연결은 저절로 끊겨요.</p>
    </>
  );
}

/** 쓰는 AI 앱을 연결하는 순서와 내가 연결한 AI. 연결하기 전에는 순서를, 연결한 뒤에는 목록을 먼저 보인다 */
export function AiSection() {
  const { value: rows, error, retry } = useLoad(getAiConnections), [adding, setAdding] = useState(false), [asked, setAsked] = useState<AiConnection | null>(null), [busy, setBusy] = useState(false);
  if (error) return <SectionFailed className={s.part} message={`연결한 AI를 불러오지 못했어요. ${error}`} onRetry={retry} />;
  if (!rows) return <Waiting><div className={s.part}><Skeleton h="220px" radius="16" /></div></Waiting>;
  async function disconnect() {
    setBusy(true);
    if (await attempt(() => deleteAiConnection(asked!.id))) {
      toast("연결을 끊었어요");
      retry();
    }
    setAsked(null);
    setBusy(false);
  }
  return (
    <>
      <div className={s.part}>
        {!rows.length ? <Guide /> : adding ? <><button type="button" className={s.back} onClick={() => setAdding(false)}><Icon name="left" size={20} />연결한 AI</button><Guide /></>
          : <><Connections rows={rows} onAsk={setAsked} /><Button onClick={() => setAdding(true)}>다른 AI 연결하기</Button></>}
      </div>
      <section className={s.part}>
        <h2>이렇게 말해 보세요</h2>
        {EXAMPLES.map(({ icon, name, about, says }) => (
          <div key={name}>
            <p className={s.group}><MenuIcon name={icon} /><span>{name}<small>{about}</small></span></p>
            <ul className={s.rows}>{says.map((it) => <li key={it}><div>{it}</div><button type="button" className={s.icon} aria-label={`‘${it}’ 복사하기`} onClick={() => void copy(it, "복사했어요. AI에게 붙여 넣어 보세요")}><Icon name="copy" size={20} /></button></li>)}</ul>
          </div>
        ))}
      </section>
      <Dialog open={asked !== null} onClose={() => setAsked(null)} title={`${asked?.clientName ?? "AI"} 연결을 끊을까요?`} actions={<><Button onClick={() => setAsked(null)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void disconnect()}>끊기</Button></>}>
        이 앱에서 더는 세종캠퍼스를 쓸 수 없어요. 만든 퀴즈는 그대로 남아요.
      </Dialog>
    </>
  );
}
