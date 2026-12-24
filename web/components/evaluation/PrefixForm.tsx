"use client";

import { useState, type FormEvent } from "react";
import { Button } from "@/components/Button";
import s from "@/components/review/review.module.css";
import { loadPrefix, savePrefix } from "@/lib/evaluation";
import { toast } from "@/lib/toast";
import e from "./evaluation.module.css";

/** 강의의견마다 앞에 넣을 문구. 학교가 정한 글자 수를 채우기 쉽게 한다. */
export function PrefixForm() {
  const [prefix, setPrefix] = useState(loadPrefix);
  function submit(event: FormEvent) {
    event.preventDefault();
    savePrefix(prefix);
    toast("저장했어요. 다음에 여는 의견부터 넣을게요.");
  }
  return (
    <details className={e.prefix}>
      <summary>의견 앞에 늘 넣을 문구</summary>
      <p className={s.about}>한 번 적어 두면 과목마다 의견 맨 앞에 넣어 드려요. 과목 화면에서 고칠 수 있어요.</p>
      <form className={s.form} onSubmit={submit}>
        <label className={s.text}>좋았던 점 앞<textarea rows={2} maxLength={200} placeholder="예: 한 학기 동안 열심히 가르쳐 주셔서 감사합니다." value={prefix.good} onChange={(it) => setPrefix({ ...prefix, good: it.target.value })} /></label>
        <label className={s.text}>개선할 점 앞<textarea rows={2} maxLength={200} placeholder="예: 전반적으로 만족해서 크게 바꿀 점은 없었습니다." value={prefix.improve} onChange={(it) => setPrefix({ ...prefix, improve: it.target.value })} /></label>
        <Button type="submit">문구 저장하기</Button>
      </form>
    </details>
  );
}
