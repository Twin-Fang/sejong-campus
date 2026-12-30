"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { AuthPanel, authStyles as s } from "@/components/AuthShell";
import { Button } from "@/components/Button";
import { Sheet } from "@/components/community/Sheet";
import { Icon } from "@/components/Icon";
import { StepBar } from "@/components/StepBar";
import { TextField } from "@/components/TextField";
import { ApiError, checkInviteCode, getMe, saveProfile, signup, type Profile } from "@/lib/api";
import { INTERESTS, interestLabel } from "@/lib/interests";
import { getInviteCode, keepInviteCode } from "@/lib/invite";
import { BENEFITS, CONSENT_NOTES, consentUses } from "@/lib/profileItems";
import { getReturnPath } from "@/lib/returnPath";
import { getSignupDraft, setSignupDraft } from "@/lib/signupDraft";
import { drawn, revealFrom } from "@/lib/reveal";
import { toast, toastError } from "@/lib/toast";
import { MoreStep } from "./MoreStep";

type Step = "consent" | "pick" | "more" | "goal" | "done";
const FIRST = 6; // 여섯 개만 먼저 보이고 나머지는 "더 보기"로 편다

// 온보딩은 내 학과를 몰라서(동의 응답에 없다) 복수전공·부전공은 가입한 뒤 주전공과 견주고 저장한다.
// 가입은 이미 끝났으니 실패해도 멈추지 않고 알려 주기만 한다
async function saveSecondMajor(secondMajor: NonNullable<Profile["secondMajor"]>) {
  try {
    if ((await getMe())?.major === secondMajor.department) toast("주전공과 같은 학과는 빼고 저장했어요.");
    else await saveProfile({ secondMajor });
  } catch {
    toastError("복수전공·부전공은 저장하지 못했어요. 내 정보에서 다시 넣어 주세요.");
  }
}

export default function OnboardingPage() {
  const router = useRouter();
  const [draft] = useState(getSignupDraft);
  const [step, setStep] = useState<Step>("consent");
  const [picked, setPicked] = useState<string[]>([]);
  const [reading, setReading] = useState(false); // 동의 내용을 펼쳤는지
  const [showAll, setShowAll] = useState(false);
  const [more, setMore] = useState<Partial<Profile>>({}); // 평점, 어학 점수, 복수전공·부전공. 넣은 것만 들어 있다
  const [goal, setGoal] = useState("");
  const [inviteCode, setInviteCode] = useState(getInviteCode);
  const [busy, setBusy] = useState(false);

  // 동의 표는 메모리에만 있다. 새로 고쳐서 사라졌으면 로그인부터 다시 한다
  useEffect(() => { if (!draft) router.replace("/login"); }, [draft, router]);
  if (!draft) return <AuthPanel screen="login">{null}</AuthPanel>;
  const { ticket, items } = draft;

  async function decline() {
    try { await signup(ticket, false, [], ""); } catch { /* 나가는 길이라 실패해도 그대로 나간다 */ }
    setSignupDraft(null);
    router.push("/login");
  }
  async function finish(careerGoal: string) {
    if (busy) return;
    setBusy(true);
    try {
      const code = inviteCode.trim();
      // 가입한 뒤에는 넣을 수 없어 틀린 코드를 먼저 알린다. 확인하지 못했으면 그대로 가입한다
      if (code && (await checkInviteCode(code).catch(() => null))?.valid === false) return toastError("초대 코드가 달라요. 다시 확인하거나 비우고 가입해 주세요.");
      const { secondMajor, ...profile } = more;
      await signup(ticket, true, picked, careerGoal, profile, code || undefined);
      setSignupDraft(null);
      keepInviteCode(null);
      if (secondMajor) await saveSecondMajor(secondMajor);
      setStep("done");
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 가입하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (err instanceof ApiError && err.status === 410) { setSignupDraft(null); setTimeout(() => router.push("/login"), 2500); }
    } finally {
      setBusy(false);
    }
  }
  const toggle = (code: string) => setPicked((now) => (now.includes(code) ? now.filter((c) => c !== code) : [...now, code]));

  if (step === "done") {
    return (
      <AuthPanel screen="done">
        <h1>준비됐어요</h1>
        <p className={s.sub}>{interestLabel(picked[0])} 소식부터 챙겨 드릴게요.</p>
        <Button variant="main" onClick={(e) => revealFrom(e.currentTarget, () => { const path = getReturnPath(); router.push(path); return drawn(path); })}>시작하기</Button>
      </AuthPanel>
    );
  }
  if (step === "consent") {
    return (
      <AuthPanel screen="step">
        <div className={s.steps}><StepBar step={1} total={4} /></div>
        <h1>반가워요.<br />세종캠퍼스를 시작해 볼까요?</h1>
        <ul className={s.uses}>
          {BENEFITS.map((it) => (
            <li key={it.title}><Icon name={it.icon} /><div><b>{it.title}</b><span>{it.about}</span></div></li>
          ))}
        </ul>
        <p className={s.consent}><span>개인정보 수집·이용 동의 <small>(필수)</small></span><Button variant="link" onClick={() => setReading(true)}>자세히</Button></p>
        {reading ? (
          <Sheet className={s.detail} title="개인정보 수집·이용 동의" onClose={() => setReading(false)} form={<>
            <h3>쓰는 곳과 정보</h3>
            <dl>{consentUses(items).map((use) => <div key={use.title}><dt>{use.title}</dt><dd>{use.detail}</dd></div>)}</dl>
            {CONSENT_NOTES.map((it) => <section key={it.title}><h3>{it.title}</h3><p>{it.about}</p></section>)}
            {/* 가입 정보가 메모리에만 있어 새 창으로 연다 */}
            <a href="/privacy" target="_blank" rel="noopener">개인정보처리방침 보기</a>
          </>} />
        ) : null}
        <div className={s.foot}>
          <Button variant="main" onClick={() => setStep("pick")}>동의하고 계속하기</Button>
          <Button variant="link" onClick={decline}>동의하지 않고 나가기</Button>
        </div>
      </AuthPanel>
    );
  }
  if (step === "pick") {
    return (
      <AuthPanel screen="step">
        <div className={s.steps}><StepBar step={2} total={4} /></div>
        <h1>어떤 소식이 궁금해요?</h1>
        <p className={s.sub}>하나만 골라도 돼요.</p>
        <div className={s.picks}>
          {INTERESTS.slice(0, showAll ? INTERESTS.length : FIRST).map((it) => (
            <button key={it.code} type="button" aria-pressed={picked.includes(it.code)} onClick={() => toggle(it.code)}>
              <span><svg className="ic" viewBox="0 0 24 24" aria-hidden="true"><path d={it.icon} /></svg></span>
              <span>{it.label}</span>
            </button>
          ))}
        </div>
        {showAll ? null : <Button variant="link" className={s.more} onClick={() => setShowAll(true)}>다른 분야 더 보기</Button>}
        <div className={s.foot}>
          <p className={s.nav}>
            <Button className={s.prev} onClick={() => setStep("consent")}>이전</Button>
            <Button variant="main" disabled={!picked.length} onClick={() => setStep("more")}>{picked.length ? `${picked.length}개 골랐어요 · 다음` : "다음"}</Button>
          </p>
        </div>
      </AuthPanel>
    );
  }
  if (step === "more") return <MoreStep values={more} onChange={setMore} onPrev={() => setStep("pick")} onNext={() => setStep("goal")} />;
  return (
    <AuthPanel screen="step">
      <div className={s.steps}><StepBar step={4} total={4} /></div>
      <h1>어떤 일을 하고 싶어요?</h1>
      <p className={s.sub}>적어 두면 맞는 소식을 먼저 챙겨 드려요.</p>
      <input className={s.goal} name="goal" maxLength={100} aria-label="하고 싶은 일" placeholder="예: 백엔드 개발자" value={goal} onChange={(e) => setGoal(e.target.value)} />
      <TextField className={s.field} label="친구 초대 코드 (선택)" name="inviteCode" autoComplete="off" autoCapitalize="characters" maxLength={20} placeholder="예: ABCD2345" value={inviteCode} onChange={(e) => setInviteCode(e.target.value)} />
      <p className={s.sub}>가입한 뒤에는 넣을 수 없어요.</p>
      <div className={s.foot}>
        <p className={s.nav}>
          <Button className={s.prev} onClick={() => setStep("more")}>이전</Button>
          <Button variant="main" onClick={() => finish(goal)}>다음</Button>
        </p>
        <Button variant="link" onClick={() => finish("")}>건너뛰기</Button>
      </div>
    </AuthPanel>
  );
}
