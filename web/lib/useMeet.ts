"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { ApiError, getMeet, saveMeetSlots, type Meet } from "./api";
import { reasonOf } from "./community";
import { useOnReturn } from "./inbox";
import { useKept } from "./kept";
import { slotsOf } from "./meet";
import { toastError } from "./toast";

const REFRESH_MS = 10_000, SAVE_DELAY_MS = 500;
const isGone = (err: unknown) => err instanceof ApiError && (err.status === 404 || err.status === 400);
/** 그사이 만든 사람이 날짜나 시간을 고쳤거나 시간을 정했다. 새로 불러오면 풀린다 */
export const isStale = (err: unknown) => err instanceof ApiError && (err.reason === "MEET_CHANGED" || err.reason === "MEET_CONFIRMED");
const sameSlots = (a: string[], b: string[]) => a.length === b.length && new Set([...a, ...b]).size === a.length;

/**
 * 약속 방 하나와 내가 칠한 시간. 다른 사람의 시간은 짧은 간격으로, 그리고 화면으로 돌아올 때 다시 불러온다.
 * 저장하지 않은 내 시간(draft)은 따로 두어 다시 불러와도 되돌아가지 않는다. autoSave면 칠한 뒤 바로 저장한다
 */
export function useMeet(id: string, autoSave: boolean) {
  const [meet, setMeet] = useState<Meet | null>(null), [failure, setFailure] = useState<unknown>(null);
  const [draft, setDraft] = useKept<string[] | null>("slots", null);
  const [saving, setSaving] = useState(false), [saved, setSaved] = useState(false), [problem, setProblem] = useState(""), [drawing, setDrawing] = useState(false);
  // 저장하거나 칠하는 사이에 떠난 요청의 응답은 옛것이라 버린다
  const stamp = useRef(0), sending = useRef<Promise<unknown>>(Promise.resolve()), latest = useRef<string[] | null>(null);

  const refresh = useCallback(() => {
    const mine = ++stamp.current;
    return getMeet(id).then((found) => {
      if (mine !== stamp.current) return;
      const table = new Set(slotsOf(found));
      setMeet(found);
      setFailure(null);
      setDraft((now) => (now && !found.confirmed ? now.filter((it) => table.has(it)) : null));
    }, (err) => { if (mine === stamp.current) setFailure(err); });
  }, [id, setDraft]);
  useEffect(() => { void refresh(); }, [refresh]);
  useOnReturn(refresh);
  const paused = saving || drawing;
  useEffect(() => {
    if (paused) return;
    const timer = setInterval(() => { if (document.visibilityState === "visible") void refresh(); }, REFRESH_MS);
    return () => clearInterval(timer);
  }, [paused, refresh]);

  const save = useCallback(async (slots: string[]): Promise<boolean> => {
    stamp.current++;
    setSaving(true);
    setProblem("");
    const request = saveMeetSlots(id, slots);
    sending.current = request.catch(() => {});
    try {
      await request;
      stamp.current++;
      setMeet((now) => now && { ...now, participants: now.participants.map((it) => (it.me ? { ...it, responded: true, slots } : it)) });
      setDraft((now) => (now && sameSlots(now, slots) ? null : now));
      setSaved(true);
      void refresh();
      return true;
    } catch (err) {
      if (isStale(err)) {
        await refresh();
        toastError("약속이 바뀌어서 새로 불러왔어요. 내 시간을 다시 확인해 주세요.");
      } else if (isGone(err)) setFailure(err);
      else setProblem(reasonOf(err));
      return false;
    } finally {
      setSaving(false);
    }
  }, [id, refresh, setDraft]);

  useEffect(() => {
    if (!autoSave || !draft || saving || drawing || problem) return;
    const timer = setTimeout(() => void save(draft), SAVE_DELAY_MS);
    return () => clearTimeout(timer);
  }, [autoSave, draft, saving, drawing, problem, save]);
  // 바로 저장하는 화면에서 칠하자마자 다른 화면으로 가도 남긴다
  useEffect(() => { latest.current = autoSave ? draft : null; });
  useEffect(() => () => {
    const left = latest.current;
    if (left) void sending.current.then(() => saveMeetSlots(id, left)).catch((err) => toastError(`내 시간을 저장하지 못했어요. ${reasonOf(err)}`));
  }, [id]);
  // 탭을 닫으면 위처럼 남길 수 없어, 저장을 마칠 때까지 브라우저가 묻는다
  const unsaved = autoSave && draft !== null && !problem;
  useEffect(() => {
    if (!unsaved) return;
    const warn = (e: BeforeUnloadEvent) => e.preventDefault();
    addEventListener("beforeunload", warn);
    return () => removeEventListener("beforeunload", warn);
  }, [unsaved]);

  const me = meet?.participants.find((it) => it.me);
  return {
    meet, draft, saving, saved, problem, save, refresh,
    /** 칠하기 시작하거나 끝냈다. 칠하는 동안에는 다시 불러오지 않는다 */
    draw: (on: boolean) => { stamp.current++; setDrawing(on); },
    /** 처음에 못 불러왔을 때만 화면을 바꾼다. 잠깐 끊긴 것이면 보던 것을 둔다 */
    failure: !meet || isGone(failure) ? failure : null, gone: isGone(failure),
    mine: draft ?? me?.slots ?? [], responded: me?.responded ?? false,
    change: (slots: string[]) => { setProblem(""); setSaved(false); setDraft(sameSlots(slots, me?.slots ?? []) ? null : slots); },
  };
}
