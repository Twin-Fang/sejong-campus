"use client";

import { useRouter } from "next/navigation";
import { useCallback, useEffect, useState } from "react";
import { Button } from "@/components/Button";
import { Chip } from "@/components/Chip";
import { Icon, type IconName } from "@/components/Icon";
import { ApiError, getAdminMe, getSettings, type Setting } from "@/lib/api";
import { toast } from "@/lib/toast";
import s from "../admin.module.css";
import { formatTime } from "./formatTime";
import { SettingRow } from "./SettingRow";

// 묶음 이름은 서버 값이라 모르는 묶음은 기본 그림을 쓴다
const GROUP_ICONS: Record<string, IconName> = { "AI 답변": "chat", "검색": "search", "이용 제한": "clock", "공지 수집": "inbox" };

export default function SettingsPage() {
  const router = useRouter();
  const [name, setName] = useState("");
  const [settings, setSettings] = useState<Setting[] | null>(null);
  const [error, setError] = useState("");
  const [query, setQuery] = useState("");
  const toLogin = useCallback(() => router.replace("/admin/login"), [router]);

  useEffect(() => {
    Promise.all([getAdminMe(), getSettings()]).then(
      ([me, list]) => { setName(me.username); setSettings(list); },
      (err) => {
        if (err instanceof ApiError && err.status === 401) return toLogin();
        setError(err instanceof ApiError ? err.message : "지금은 설정을 불러오지 못했어요. 잠시 뒤 다시 열어 주세요.");
      },
    );
  }, [toLogin]);

  if (error) return <p role="alert">{error}</p>;
  if (!settings) return <p role="status">불러오고 있어요</p>;

  const empty = settings.filter((x) => !x.configured);
  const last = settings.filter((x) => x.updatedAt).sort((a, b) => Date.parse(b.updatedAt!) - Date.parse(a.updatedAt!))[0];
  const groups = [...new Set(settings.map((x) => x.group))];

  function saved(changed: Setting, done = "저장했어요") {
    setSettings((now) => now!.map((x) => (x.key === changed.key ? changed : x)));
    toast(`${changed.label}: ${done}`);
  }
  const word = query.trim().toLowerCase();
  const found = word ? settings.filter((x) => `${x.group} ${x.label} ${x.description} ${x.key}`.toLowerCase().includes(word)) : [];
  function jump(key: string) {
    const input = document.getElementById(`setting-${key}`)?.querySelector<HTMLElement>("input, textarea, button");
    input?.scrollIntoView({ block: "center", behavior: "smooth" });
    input?.focus({ preventScroll: true });
    setQuery("");
  }

  return (
    <>
      {/* 비어 있는 값은 서버 환경 설정 값을 대신 써서, 넣으라고 재촉하지 않는다 */}
      <h1 className={s.title}>{empty.length ? `${name} 님, ${empty.length}개는 서버 값을 쓰고 있어요` : `${name} 님, 모두 직접 넣었어요`}</h1>
      {empty.length ? (
        <>
          <p className={s.count}>바꾸고 싶은 것만 직접 넣어 주세요</p>
          <div className={s.chips}>
            {empty.map((x) => <Chip key={x.key} onClick={() => jump(x.key)}>{x.label}</Chip>)}
          </div>
        </>
      ) : null}
      <form role="search" className={s.search} onSubmit={(e) => { e.preventDefault(); if (found[0]) jump(found[0].key); }}>
        <input type="search" className={s.input} aria-label="설정 검색" placeholder="설정 이름을 검색해 보세요" value={query} onChange={(e) => setQuery(e.target.value)} />
        {word ? (
          // Safari는 버튼을 눌러도 초점을 주지 않아, 누르는 동안 검색창의 초점을 지켜야 목록이 닫히지 않는다
          <ul className={s.results} onMouseDown={(e) => e.preventDefault()}>
            {found.map((x) => <li key={x.key}><button type="button" onClick={() => jump(x.key)}><strong>{x.label}</strong><span>{x.group}</span></button></li>)}
            {found.length ? null : <li className={s.none} role="status">다른 낱말로 검색해 보세요</li>}
          </ul>
        ) : null}
      </form>
      {groups.map((group) => (
        <section key={group} className={s.section}>
          <h2 className={s.group}><Icon name={GROUP_ICONS[group] ?? "list"} />{group}</h2>
          <div className={s.grid}>
            {settings.filter((x) => x.group === group).map((x) => <SettingRow key={x.key} setting={x} onSaved={saved} onUnauthorized={toLogin} />)}
          </div>
        </section>
      ))}
      <footer className={s.finish}>
        <p>여기까지예요. {last ? `마지막 변경은 ${formatTime(last.updatedAt!)}, ${last.updatedBy} 님이에요.` : ""}</p>
        <Button onClick={() => scrollTo({ top: 0, behavior: "smooth" })}>맨 위로</Button>
      </footer>
    </>
  );
}
