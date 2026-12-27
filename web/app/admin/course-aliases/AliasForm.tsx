"use client";

import { Button, Modal, Textarea } from "@mantine/core";
import { useState, type FormEvent } from "react";
import { putCourseAliases, type CourseAlias } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import s from "../members/members.module.css";
import { useFail } from "../useLoad";

const MOST = 20, LONGEST = 100;

/** 과목 하나의 별칭을 고치는 창. 한 줄이 별칭 하나다. */
export function AliasForm({ course, onClose, onSaved }: { course: CourseAlias; onClose: () => void; onSaved: () => void }) {
  const fail = useFail();
  const [text, setText] = useState(course.aliases.join("\n")), [busy, setBusy] = useState(false);
  const aliases = [...new Set(text.split("\n").map((line) => line.trim()).filter(Boolean))];
  const error = aliases.length > MOST ? `별칭은 ${MOST}개까지 넣을 수 있어요.` : aliases.some((it) => it.length > LONGEST) ? `별칭 하나는 ${LONGEST}자까지 적을 수 있어요.` : null;

  async function submit(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    try {
      await putCourseAliases(course.courseName, aliases);
      toast("저장했어요");
      onSaved();
    } catch (err) {
      const message = fail(err, "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
      setBusy(false);
    }
  }

  return (
    <Modal opened onClose={onClose} title={course.courseName} closeButtonProps={{ "aria-label": "닫기" }}>
      <form className={s.form} onSubmit={submit}>
        <Textarea data-autofocus label="별칭" description="한 줄에 하나씩 적어 주세요. 모두 지우면 과목 이름으로만 찾아요." autosize minRows={4} maxRows={12} value={text} error={error} onChange={(e) => setText(e.currentTarget.value)} />
        <Button type="submit" loading={busy} disabled={!!error}>저장하기</Button>
      </form>
    </Modal>
  );
}
