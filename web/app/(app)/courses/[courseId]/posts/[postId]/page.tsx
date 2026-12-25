"use client";

import { use, useCallback, useEffect } from "react";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { CourseFailed } from "@/components/course/CourseFailed";
import { CourseSkeleton } from "@/components/course/CourseSkeleton";
import { PasswordAgain } from "@/components/course/PasswordAgain";
import s from "@/components/course/course.module.css";
import { Icon } from "@/components/Icon";
import ui from "@/components/ui.module.css";
import { ApiError, getEcampusPost, readEcampusPost, SCHOOL_LOGIN_REQUIRED } from "@/lib/api";
import { COURSES, fullTime, postedLabel } from "@/lib/ecampus";
import { useLoad } from "@/lib/useLoad";

/** 과목 글 하나. 내용은 저장하지 않고 열 때마다 집현캠퍼스에서 받는다 */
export default function CoursePostPage({ params }: { params: Promise<{ courseId: string; postId: string }> }) {
  const { courseId, postId } = use(params), { value, failure, retry } = useLoad(useCallback(() => getEcampusPost(postId), [postId])), read = !!value;
  useEffect(() => { if (read) readEcampusPost(postId).catch(() => {}); }, [read, postId]);
  const back = <BackLink className={`${c.back} hit`} home={`${COURSES}/${courseId}`} />;
  if (failure instanceof ApiError && failure.reason === SCHOOL_LOGIN_REQUIRED) return <div className={`${s.page} ${s.narrow}`}>{back}<PasswordAgain onConnected={retry} /></div>;
  if (failure) return <CourseFailed error={failure} title="글을 찾지 못했어요" />;
  if (!value) return <CourseSkeleton />;
  const { post, courseName, postedAt, content, attachments, hasImages } = value;
  return (
    <article className={`${s.page} ${s.narrow}`}>
      {back}
      <h1>{post.title}</h1>
      <p className={s.about}>{[courseName, postedAt ? fullTime(postedAt) : postedLabel(post.postedOn)].filter(Boolean).join(" · ")}</p>
      {content ? <p className={s.content}>{content}</p> : null}
      {attachments.length ? <ul className={s.files} aria-label="첨부 파일">{attachments.map((it) => <li key={it}><Icon name="clip" size={20} />{it}</li>)}</ul> : null}
      {hasImages || attachments.length ? <p className={s.about}>{hasImages && attachments.length ? "그림과 첨부 파일은" : hasImages ? "그림은" : "첨부 파일은"} 집현캠퍼스에서 볼 수 있어요.</p> : null}
      <p className={s.none}><a href={post.url} target="_blank" rel="noopener noreferrer" className={ui.btn}>집현캠퍼스에서 열기</a></p>
    </article>
  );
}
