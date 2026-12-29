"use client";

import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useCallback, useState } from "react";
import { Button } from "@/components/Button";
import { Icon } from "@/components/Icon";
import { Logo } from "@/components/Logo";
import { StateScreen } from "@/components/state/StateScreen";
import ui from "@/components/ui.module.css";
import { Wordmark } from "@/components/Wordmark";
import { aiAuthorizeUrl, answerAiConsent, ApiError, getAiConsent, getMe, type AiConsent, type Me } from "@/lib/api";
import { AI_CONNECT, AI_GUIDE, isKnownHost, isSafeRedirect } from "@/lib/aiConnect";
import { reasonOf } from "@/lib/community";
import { setReturnPath } from "@/lib/returnPath";
import { toastError } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";
import s from "./connect.module.css";

const CANNOT = ["위에 없는 내 정보를 보거나 고치기", "포털 비밀번호 보기"];
const isExpired = (err: unknown) => err instanceof ApiError && err.status === 410;

const Expired = () => <StateScreen art="gone" title="연결할 시간이 지났어요" desc="쓰던 AI 앱에서 연결하기를 다시 눌러 주세요." main={<Link href={AI_GUIDE} className={`${ui.btn} ${ui.main}`}>연결하는 방법 보기</Link>} />;

/** 로그인하지 않았으면 로그인하고 돌아와 서버의 허용 절차로 가고(request), 로그인했으면 허용할지 묻는다(state) */
export function Connect() {
  const router = useRouter(), params = useSearchParams(), request = params.get("request"), state = params.get("state"), here = `${AI_CONNECT}?${params}`;
  const { value, error, failure, retry } = useLoad(useCallback(async () => {
    const me = await getMe();
    if (!me) {
      setReturnPath(here);
      router.replace("/login");
    } else if (state) return { me, state, consent: await getAiConsent(state) };
    else if (request) location.replace(aiAuthorizeUrl(request));
    return null;
  }, [here, request, state, router]));
  if (isExpired(failure) || (!request && !state)) return <Expired />;
  if (error) return <StateScreen art="fail" title="연결 요청을 불러오지 못했어요" desc={error} main={<Button variant="main" onClick={retry}>다시 시도하기</Button>} />;
  return value ? <Consent {...value} /> : null;
}

function Consent({ me, state, consent: { clientName, host, local, permissions } }: { me: Me; state: string; consent: AiConsent }) {
  const isUnknown = !local && !isKnownHost(host), [checked, setChecked] = useState(false), [busy, setBusy] = useState(false), [answer, setAnswer] = useState<"allowed" | "refused" | "expired" | null>(null);
  async function send(allowed: boolean) {
    setBusy(true);
    try {
      const { redirectUrl } = await answerAiConsent(state, allowed);
      if (!isSafeRedirect(redirectUrl)) return toastError("이 앱으로는 돌아갈 수 없어요. 다른 AI 앱에서 연결해 주세요.");
      setAnswer(allowed ? "allowed" : "refused");
      location.assign(redirectUrl);
    } catch (err) {
      if (isExpired(err)) return setAnswer("expired");
      toastError(reasonOf(err));
      setBusy(false);
    }
  }
  if (answer === "expired") return <Expired />;
  const brand = <div className={s.brand}><Logo /><Wordmark /></div>;
  if (answer) {
    return (
      <main className={s.root}>
        {brand}
        <div className={s.move} role="status">
          <i className={s.spin} />
          <h1>{answer === "allowed" ? "허용했어요" : "연결하지 않고 돌아가요"}</h1>
          <p>{local ? "이 컴퓨터의 앱으로 돌아가고 있어요. 앱에 연결했다고 나오면 이 창은 닫아도 돼요." : "쓰던 AI 앱으로 돌아가고 있어요."}</p>
        </div>
      </main>
    );
  }
  return (
    <main className={s.root}>
      {brand}
      <div className={s.col}>
        <h1>이 AI 앱을 세종캠퍼스에 연결할까요?</h1>
        <dl className={s.who}>
          <div><dt>앱 이름</dt><dd>{clientName}</dd></div>
          <div><dt>돌아갈 주소</dt><dd>{local ? "이 컴퓨터에서 실행 중인 앱" : host}</dd></div>
          <div><dt>연결할 계정</dt><dd>{[me.name, me.major].filter(Boolean).join(" · ")}</dd></div>
        </dl>
        {local ? <div className={s.warn}><p><strong>방금 이 컴퓨터에서 연결을 시작했나요?</strong>시작한 적이 없다면 허용하지 마세요.</p></div> : null}
        {isUnknown ? (
          <div className={s.warn}>
            <p><strong>처음 보는 주소예요</strong>이름은 앱이 스스로 정한 거라 실제와 다를 수 있어요. 주소를 꼭 확인해 주세요.</p>
            <label><input type="checkbox" checked={checked} onChange={(e) => setChecked(e.target.checked)} />내가 연결을 시작했고, 아는 주소예요</label>
          </div>
        ) : null}
        <h2>허용하면 할 수 있어요</h2>
        <ul>{permissions.map((it) => <li key={it}><Icon name="check" size={22} />{it}</li>)}</ul>
        <h2>허용해도 할 수 없어요</h2>
        <ul className={s.no}>{CANNOT.map((it) => <li key={it}><Icon name="no" size={22} />{it}</li>)}</ul>
        <p className={s.note}>AI가 본 내용은 {local ? "이 앱을 거쳐 AI 회사로" : "이 AI 앱으로"} 보내요. 내 정보의 ‘AI 연결’에서 언제든 끊을 수 있어요.</p>
      </div>
      <div className={s.acts}>
        <Button disabled={busy} onClick={() => void send(false)}>허용하지 않기</Button>
        <Button variant="main" disabled={busy || (isUnknown && !checked)} onClick={() => void send(true)}>허용하고 연결하기</Button>
      </div>
    </main>
  );
}
