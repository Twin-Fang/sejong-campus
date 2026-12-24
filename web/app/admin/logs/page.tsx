"use client";

import { Button, NativeSelect } from "@mantine/core";
import { useCallback, useEffect, useRef, useState } from "react";
import { Chip } from "@/components/Chip";
import { getLogContent, getLogFiles, logDownloadUrl, type LogSource } from "@/lib/api";
import a from "../admin.module.css";
import d from "../dashboard.module.css";
import m from "../members/members.module.css";
import { useLoad } from "../useLoad";
import s from "./logs.module.css";

const SOURCES: [LogSource, string][] = [["BACKEND", "서버"], ["WORKER", "워커"], ["FRONTEND", "웹"]];
const size = (bytes: number) => bytes < 1024 * 1024 ? `${Math.ceil(bytes / 1024)}KB` : `${(bytes / 1024 / 1024).toFixed(1)}MB`;

function Failed({ error, retry }: { error: string; retry: () => void }) {
  return <div role="alert"><p>{error}</p><Button variant="default" onClick={retry}>다시 시도하기</Button></div>;
}

function Content({ source, date }: { source: LogSource; date: string }) {
  const { data, error, reload } = useLoad(useCallback(() => getLogContent(source, date), [source, date]));
  const box = useRef<HTMLPreElement>(null);
  // 최근 로그가 맨 아래에 있다
  useEffect(() => { box.current?.scrollTo(0, box.current.scrollHeight); }, [data]);
  if (error) return <Failed error={error} retry={() => void reload()} />;
  if (!data) return <p role="status">불러오고 있어요</p>;
  return (
    <>
      <div className={m.row}>
        <p className={m.count}>{data.truncated ? "최근 로그만 보여요. 내려받으면 하루치를 모두 볼 수 있어요." : "하루치를 모두 보여 줘요."}</p>
        <Button variant="default" onClick={() => void reload()}>새로 고치기</Button>
      </div>
      <pre ref={box} className={s.text} tabIndex={0} aria-label="로그 내용">{data.text}</pre>
    </>
  );
}

function Days({ source }: { source: LogSource }) {
  const { data, error, reload } = useLoad(useCallback(() => getLogFiles(source), [source]));
  const [picked, setPicked] = useState("");
  if (error) return <Failed error={error} retry={() => void reload()} />;
  if (!data) return <p role="status">불러오고 있어요</p>;
  if (!data.length) return <p className={m.empty}>로그가 쌓이면 여기에 날짜별로 보여요</p>;
  const date = picked || data[0].date;
  return (
    <>
      <div className={s.bar}>
        <NativeSelect label="날짜" value={date} onChange={(e) => setPicked(e.currentTarget.value)}
          data={data.map((f) => ({ value: f.date, label: `${f.date} (${size(f.size)})` }))} />
        <Button component="a" href={logDownloadUrl(source, date)}>내려받기</Button>
      </div>
      <Content key={date} source={source} date={date} />
    </>
  );
}

/** 서버, 워커, 웹이 날짜별로 쌓은 로그. */
export default function LogsPage() {
  const [source, setSource] = useState<LogSource>("BACKEND");
  return (
    <>
      <h1 className={d.hidden}>로그</h1>
      <div className={a.chips} role="group" aria-label="로그 종류">
        {SOURCES.map(([key, label]) => <Chip key={key} selected={source === key} onClick={() => setSource(key)}>{label}</Chip>)}
      </div>
      <Days key={source} source={source} />
    </>
  );
}
