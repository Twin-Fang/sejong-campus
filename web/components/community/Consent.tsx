"use client";

import Link from "next/link";
import { useState } from "react";
import { Button } from "@/components/Button";
import ui from "@/components/ui.module.css";
import { consentCommunity } from "@/lib/api";
import { attempt, myLabel } from "@/lib/community";
import { useMe, useSetMe } from "@/lib/me";
import s from "./community.module.css";

/** 커뮤니티에 처음 들어올 때 한 번 보인다. 동의해야 글을 볼 수 있다. */
export function Consent() {
  const me = useMe(), setMe = useSetMe();
  const [sending, setSending] = useState(false);
  async function agree() {
    setSending(true);
    if (await attempt(consentCommunity)) setMe({ ...me, communityConsented: true });
    else setSending(false);
  }
  return (
    <div className={s.consent}>
      <h1>세종대 학생만 쓰는 커뮤니티예요</h1>
      <dl>
        <div><dt>이름은 글마다 골라요</dt><dd>익명, 반익명, 이름 공개 중에서 골라요. 반익명은 ‘{myLabel(me, "PARTIAL")}’처럼 보여요.</dd></div>
        <div><dt>전체 학번은 보여 주지 않아요</dt><dd>{me.admissionYear ? `다른 학생에게는 ‘${me.admissionYear}학번’처럼 입학 연도만 보여요.` : "다른 학생에게는 학과와 이름만 보여요."}</dd></div>
        <div><dt>익명은 이름을 숨기는 기능이에요</dt><dd>다른 학생에게는 ‘{myLabel(me, "ANONYMOUS")}’처럼 보여요.</dd></div>
        <div><dt>서로 지켜 주세요</dt><dd>욕설, 광고, 남의 개인정보가 있는 글은 숨기고, 되풀이하면 한동안 글을 쓸 수 없어요.</dd></div>
      </dl>
      <div className={s.dock}>
        <Button variant="main" disabled={sending} onClick={agree}>동의하고 시작하기</Button>
        <Link href="/" className={`${ui.btn} ${ui.link}`}>동의하지 않고 나가기</Link>
      </div>
    </div>
  );
}
