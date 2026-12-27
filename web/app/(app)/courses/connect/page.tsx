"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { PasswordAgain } from "@/components/course/PasswordAgain";
import s from "@/components/course/course.module.css";
import { Icon, type IconName } from "@/components/Icon";
import { ApiError, connectEcampus, SCHOOL_LOGIN_REQUIRED } from "@/lib/api";
import { reasonOf } from "@/lib/community";
import { COURSES } from "@/lib/ecampus";
import { toastError } from "@/lib/toast";

const TERMS: { icon: IconName; title: string; about: string }[] = [
  { icon: "inbox", title: "가져와요", about: "과목, 공지와 자료의 제목, 과제와 영상의 마감" },
  { icon: "lock", title: "저장해요", about: "가져온 제목과 날짜, 암호화한 학교 비밀번호" },
  { icon: "eyeClosed", title: "열지 않아요", about: "영상과 퀴즈는 열지 않아서 출석에 영향이 없어요." },
  { icon: "link", title: "언제든 끊을 수 있어요", about: "끊으면 가져온 것을 바로 지워요." },
];

/** 집현캠퍼스를 연결하기 전에 무엇을 가져오고 저장하는지 알리고 동의를 받는다 */
export default function ConnectPage() {
  const router = useRouter(), [busy, setBusy] = useState(false), [password, setPassword] = useState(false);
  const done = () => router.replace(COURSES);
  async function connect() {
    setBusy(true);
    try {
      await connectEcampus();
      done();
    } catch (err) {
      if (err instanceof ApiError && err.reason === SCHOOL_LOGIN_REQUIRED) setPassword(true);
      else toastError(reasonOf(err));
      setBusy(false);
    }
  }
  return (
    <div className={`${s.page} ${s.narrow}`}>
      <BackLink className={`${c.back} hit`} home={COURSES} />
      <h1>집현캠퍼스를 연결할까요?</h1>
      <p className={s.about}>세종캠퍼스는 학교가 만든 서비스가 아니에요. 내 과목만 가져와요.</p>
      {password ? <PasswordAgain onConnected={done} /> : (
        <>
          <dl className={s.terms}>{TERMS.map((it) => <div key={it.title}><Icon name={it.icon} /><dt>{it.title}</dt><dd>{it.about}</dd></div>)}</dl>
          <div className={s.acts}>
            <Button variant="main" disabled={busy} onClick={() => void connect()}>{busy ? "연결하고 있어요" : "동의하고 연결하기"}</Button>
            <Button variant="link" onClick={() => router.push("/study")}>연결하지 않고 나가기</Button>
          </div>
        </>
      )}
    </div>
  );
}
