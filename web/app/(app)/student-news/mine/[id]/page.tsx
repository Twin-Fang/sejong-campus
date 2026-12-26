"use client";

import Link from "next/link";
import { useRouter } from "next/navigation";
import { use, useCallback, useState } from "react";
import { BackLink } from "@/components/BackLink";
import { Button } from "@/components/Button";
import c from "@/components/community/community.module.css";
import { Dialog } from "@/components/Dialog";
import { Skeleton, Waiting } from "@/components/Skeleton";
import { LoadFailed, Missing } from "@/components/state/AppStates";
import { UploadedBy } from "@/components/official/Author";
import { NewsFacts } from "@/components/studentNews/NewsFacts";
import { Poster } from "@/components/studentNews/Poster";
import s from "@/components/studentNews/studentNews.module.css";
import ui from "@/components/ui.module.css";
import { ApiError, deleteStudentNews, getMyStudentNews, studentNewsPosterUrl, takeDownStudentNews } from "@/lib/api";
import { attempt } from "@/lib/community";
import { kindLabel, MY_NEWS, NEWS, stateOf } from "@/lib/studentNews";
import { toast } from "@/lib/toast";
import { useLoad } from "@/lib/useLoad";

const ASKS = {
  CANCEL: { title: "신청을 거둘까요?", desc: "적은 내용도 함께 지워요.", label: "거두기", done: "신청을 거뒀어요" },
  DOWN: { title: "소식을 내릴까요?", desc: "다른 학생에게 보이지 않아요. 다시 올리려면 새로 신청해 주세요.", label: "내리기", done: "소식을 내렸어요" },
  DELETE: { title: "이 소식을 지울까요?", desc: "포스터와 내용을 지우고 이 목록에서도 빠져요.", label: "지우기", done: "소식을 지웠어요" },
};

export default function MyStudentNewsOnePage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = use(params), router = useRouter(), { value, error, failure, retry } = useLoad(useCallback(() => getMyStudentNews(id), [id]));
  const [asking, setAsking] = useState<keyof typeof ASKS>("DOWN"), [open, setOpen] = useState(false), [busy, setBusy] = useState(false);
  if (failure instanceof ApiError && [400, 403, 404].includes(failure.status)) return <Missing title="소식을 찾지 못했어요" />;
  if (error) return <LoadFailed title="소식을 불러오지 못했어요" desc={error} />;
  if (!value) return <Waiting><div className={`${s.page} ${s.narrow}`}><div className={s.top} /><div className={s.state}><h1><Skeleton w="8em" /></h1><p><Skeleton w="70%" /></p></div></div></Waiting>;
  const { news, status, edit } = value, { label, tone, about } = stateOf(value), live = status === "APPROVED" && !news.ended;
  // 고친 내용이 있으면 올린 사람은 그것을 본다
  const shown = live && edit ? edit.content : news, editing = `${MY_NEWS}/${id}/edit`, ask = (next: keyof typeof ASKS) => { setAsking(next); setOpen(true); };
  async function run() {
    setBusy(true);
    const ok = await attempt(() => (asking === "DOWN" ? takeDownStudentNews(id) : deleteStudentNews(id)));
    setBusy(false);
    setOpen(false);
    if (!ok) return;
    toast(ASKS[asking].done);
    if (asking === "DOWN") retry(); else router.replace(MY_NEWS);
  }
  return (
    <div className={`${s.page} ${s.narrow}`}>
      <BackLink className={`${c.back} hit`} home={MY_NEWS} />
      <div className={s.state} data-tone={tone}><h1>{label}</h1><p>{about}</p></div>
      <div className={s.acts} style={{ marginTop: 14 }}>
        {live ? <Link href={`${NEWS}/${id}`} className={`${ui.btn} ${ui.danger}`}>소식 보기</Link> : null}
        {live || status === "PENDING" ? <Link href={editing} className={ui.btn}>고치기</Link> : null}
        {status === "REJECTED" || status === "HIDDEN" ? <Link href={editing} className={`${ui.btn} ${ui.danger}`}>고쳐서 다시 신청하기</Link> : null}
        {status === "APPROVED" && news.ended ? <Link href={`${NEWS}/new?from=${id}`} className={ui.btn}>같은 내용으로 새로 올리기</Link> : null}
        {live ? <Button onClick={() => ask("DOWN")}>내리기</Button> : status === "PENDING" ? <Button onClick={() => ask("CANCEL")}>신청 거두기</Button> : <Button onClick={() => ask("DELETE")}>지우기</Button>}
      </div>
      <ul className={s.strip}>{shown.posterIds.map((it, i) => <li key={it}><Poster src={studentNewsPosterUrl(id, it)} alt={`${shown.title} 포스터 ${i + 1}`} /></li>)}</ul>
      <p className={s.kind}>{kindLabel(shown.kind)}</p>
      <h2 className={s.name}>{shown.title}</h2>
      <NewsFacts news={shown} host={news.host} />
      <UploadedBy uploader={value.uploader} />
      <p className={s.text}>{shown.description}</p>
      {shown.linkUrl ? <p className={s.source}><a href={shown.linkUrl} target="_blank" rel="noopener noreferrer nofollow">{shown.linkUrl}</a></p> : null}
      <Dialog open={open} onClose={() => setOpen(false)} title={ASKS[asking].title} actions={<><Button onClick={() => setOpen(false)}>닫기</Button><Button variant="danger" disabled={busy} onClick={() => void run()}>{ASKS[asking].label}</Button></>}>{ASKS[asking].desc}</Dialog>
    </div>
  );
}
