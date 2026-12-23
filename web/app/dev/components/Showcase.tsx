"use client";

import { useState } from "react";
import { Button } from "@/components/Button";
import { Dialog } from "@/components/Dialog";
import { Icon, ICON_NAMES, playHit } from "@/components/Icon";
import { KnowledgeGraph } from "@/components/KnowledgeGraph";
import { Logo } from "@/components/Logo";
import { StepBar } from "@/components/StepBar";
import { TextField } from "@/components/TextField";
import { ThemeToggle } from "@/components/ThemeToggle";
import { Wordmark } from "@/components/Wordmark";
import { toast } from "@/lib/toast";

const h2 = { fontSize: 13, fontWeight: 600, color: "var(--seed-color-fg-neutral-subtle)", margin: "40px 0 14px" } as const;
const row = { display: "flex", flexWrap: "wrap", alignItems: "center", gap: 16 } as const;

export function Showcase() {
  const [open, setOpen] = useState(false);
  const [step, setStep] = useState(1);
  const [picked, setPicked] = useState("");
  return (
    <main style={{ maxWidth: 720, margin: "0 auto", padding: "24px 20px 80px" }}>
      <header style={{ ...row, justifyContent: "space-between" }}>
        <span style={{ ...row, gap: 10 }}><Logo /><Wordmark /></span>
        <ThemeToggle />
      </header>

      <h2 style={h2}>워드마크</h2>
      <div style={{ paddingTop: 56 }}><Wordmark height={64} /></div>

      <h2 style={h2}>아이콘 (올리거나 누르면 움직여요)</h2>
      <div style={row}>
        {ICON_NAMES.map((name) => (
          <button key={name} type="button" className="hit" aria-label={name} onClick={(e) => playHit(e.currentTarget)} style={{ border: 0, background: "none", color: "inherit", padding: 10, cursor: "pointer" }}>
            <Icon name={name} />
          </button>
        ))}
      </div>

      <h2 style={h2}>버튼</h2>
      <div style={{ display: "grid", gap: 12, maxWidth: 400 }}>
        <Button variant="main">로그인하기</Button>
        <Button variant="main" disabled>다음</Button>
        <div style={row}>
          <Button>닫기</Button>
          <Button variant="danger">탈퇴하기</Button>
          <Button variant="link">건너뛰기</Button>
        </div>
      </div>

      <h2 style={h2}>입력칸</h2>
      <div style={{ display: "grid", gap: 20, maxWidth: 400 }}>
        <TextField label="학번" inputMode="numeric" maxLength={8} placeholder="학번 8자리" autoComplete="off" />
        <TextField label="포털 비밀번호" type="password" autoComplete="off" />
      </div>

      <h2 style={h2}>단계 막대</h2>
      <div style={{ maxWidth: 400 }}>
        <StepBar step={step} total={3} />
        <div style={{ ...row, marginTop: 16 }}>
          <Button onClick={() => setStep((n) => Math.max(1, n - 1))}>이전</Button>
          <Button onClick={() => setStep((n) => Math.min(3, n + 1))}>다음</Button>
        </div>
      </div>

      <h2 style={h2}>확인 창</h2>
      <Button onClick={() => setOpen(true)}>탈퇴 확인 창 열기</Button>
      <Dialog open={open} onClose={() => setOpen(false)} title="정말 탈퇴할까요?" actions={<><Button onClick={() => setOpen(false)}>닫기</Button><Button variant="danger" onClick={() => setOpen(false)}>탈퇴하기</Button></>}>
        저장한 공지와 관심 분야, 포털에서 받은 정보를 모두 지워요. 지운 정보는 되돌릴 수 없어요.
      </Dialog>

      <h2 style={h2}>토스트와 스낵바</h2>
      <div style={row}>
        <Button onClick={() => toast("저장했어요")}>토스트 띄우기</Button>
        <Button onClick={() => toast("저장을 풀었어요", { label: "되돌리기", onClick: () => setPicked("되돌렸어요") })}>스낵바 띄우기</Button>
      </div>

      <h2 style={h2}>지식 그래프 (점을 누르면 이름을 알려 줘요)</h2>
      <div style={{ height: 340 }}><KnowledgeGraph onPick={setPicked} /></div>
      <p role="status" style={{ minHeight: 24, margin: "8px 0 0", fontWeight: 600 }}>{picked ? `${picked} 알려줘` : ""}</p>
    </main>
  );
}
