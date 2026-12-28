"use client";

import Link from "next/link";
import { useState, type FormEvent } from "react";
import { Button } from "@/components/Button";
import { LeaveGuard } from "@/components/LeaveGuard";
import { TextField } from "@/components/TextField";
import ui from "@/components/ui.module.css";
import { ApiError, saveIntroduction, type Introduction } from "@/lib/api";
import { EMPTY_INTRODUCTION, LINK_FIELDS, toLink, type LinkKey } from "@/lib/introduction";
import { useKept } from "@/lib/kept";
import { useMe, useSetMe } from "@/lib/me";
import { toast, toastError } from "@/lib/toast";
import { AvatarSection } from "./AvatarSection";
import { PhotoSection } from "./PhotoSection";
import s from "./introduction.module.css";

const HEADLINE_MAX = 60, ABOUT_MAX = 500;
const linkInputs = (from: Introduction): Record<LinkKey, string> => ({ github: from.github ?? "", instagram: from.instagram ?? "", linkedin: from.linkedin ?? "", website: from.website ?? "" });

/** 프로필 꾸미기: 한 줄 소개, 자기소개, 링크, 공개 여부 */
export function IntroductionSection() {
  const me = useMe(), setMe = useSetMe();
  const saved = me.introduction ?? EMPTY_INTRODUCTION;
  const [headline, setHeadline] = useKept("headline", saved.headline);
  const [about, setAbout] = useKept("about", saved.about);
  const [links, setLinks] = useKept("links", linkInputs(saved));
  const [published, setPublished] = useKept("published", saved.published);
  const [wrong, setWrong] = useState<LinkKey | null>(null);
  const [busy, setBusy] = useState(false);
  const path = `/members/${me.id}`;

  async function submit(e: FormEvent) {
    e.preventDefault();
    if (busy) return;
    const invalid = LINK_FIELDS.find(({ key }) => toLink(key, links[key]) === undefined);
    setWrong(invalid?.key ?? null);
    if (invalid) return toastError(invalid.error);
    const link = (key: LinkKey) => toLink(key, links[key]) ?? null;
    const next: Introduction = { headline: headline.trim(), about: about.trim(), github: link("github"), instagram: link("instagram"), linkedin: link("linkedin"), website: link("website"), published };
    setBusy(true);
    try {
      setMe(await saveIntroduction(next));
      setLinks(linkInputs(next)); // 아이디만 적었어도 저장한 주소를 보인다
      toast(published && !me.profileHidden ? "저장했어요. 이제 다른 학생이 볼 수 있어요." : "저장했어요. 지금은 나만 볼 수 있어요.");
    } catch (err) {
      toastError(err instanceof ApiError ? err.message : "지금은 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
    } finally {
      setBusy(false);
    }
  }
  async function copy() {
    try { await navigator.clipboard.writeText(location.origin + path); toast("프로필 주소를 복사했어요"); }
    catch { toastError("주소를 복사하지 못했어요. 프로필을 열어 주소창에서 복사해 주세요."); }
  }
  return (
    <>
      {me.profileHidden ? <p className={s.hidden} role="status">지금은 나만 볼 수 있어요. 내용을 고치면 확인한 뒤 다시 보여 드려요.</p> : null}
      <PhotoSection />
      <AvatarSection />
      <LeaveGuard now={[headline.trim(), about.trim(), links, published]} from={[saved.headline, saved.about, linkInputs(saved), saved.published]} />
      <form className={s.form} onSubmit={submit} noValidate>
        <div>
          <TextField label="한 줄 소개" placeholder="어떤 사람인지 한 줄로 알려 주세요" maxLength={HEADLINE_MAX} value={headline} onChange={(e) => setHeadline(e.target.value)} />
          <p className={s.count}>{headline.length}/{HEADLINE_MAX}</p>
        </div>
        <div>
          <label className={`${ui.field} ${s.about}`}>
            자기소개
            <textarea rows={6} placeholder="해 본 일, 관심 있는 것, 함께하고 싶은 일을 적어 보세요" maxLength={ABOUT_MAX} value={about} onChange={(e) => setAbout(e.target.value)} />
          </label>
          <p className={s.count}>{about.length}/{ABOUT_MAX}</p>
        </div>
        {LINK_FIELDS.map(({ key, label, placeholder }) => (
            <TextField
              key={key} label={label} placeholder={placeholder} autoComplete="off" autoCapitalize="none" spellCheck={false} maxLength={300}
              aria-invalid={wrong === key}
              value={links[key]} onChange={(e) => { setLinks({ ...links, [key]: e.target.value }); setWrong(null); }}
            />
        ))}
        <label className={s.publish}>
          <input type="checkbox" checked={published} onChange={(e) => setPublished(e.target.checked)} />
          <span>
            <b>다른 학생에게 공개하기</b>
            <small>로그인한 학생이 프로필 사진이나 캐릭터, 이름, 입학 연도, 학과, 관심 분야와 위에 적은 내용을 볼 수 있어요. 커뮤니티에서 이름을 공개하고 쓴 글과 댓글에서도 프로필로 올 수 있어요. 전체 학번과 성적은 보이지 않아요.</small>
          </span>
        </label>
        <Button type="submit" variant="main" disabled={busy}>저장하기</Button>
      </form>
      {saved.published && !me.profileHidden ? (
        <p className={s.acts}>
          <Link href={path} className={ui.btn}>공개된 프로필 보기</Link>
          <Button onClick={copy}>프로필 주소 복사하기</Button>
        </p>
      ) : null}
    </>
  );
}
