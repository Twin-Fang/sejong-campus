"use client";

import Link from "next/link";
import { use, useCallback } from "react";
import { BackLink } from "@/components/BackLink";
import { CourseRoom } from "@/components/chat/CourseRooms";
import c from "@/components/community/community.module.css";
import { CourseAlarm } from "@/components/course/CourseAlarm";
import { CourseFailed } from "@/components/course/CourseFailed";
import { CourseSkeleton } from "@/components/course/CourseSkeleton";
import { PostRow } from "@/components/course/PostRow";
import { Todos } from "@/components/course/Tasks";
import s from "@/components/course/course.module.css";
import { Icon } from "@/components/Icon";
import { getCourseChats, getEcampusCourse, type EcampusCourse, type EcampusPost } from "@/lib/api";
import { aboutCourse, COURSES } from "@/lib/ecampus";
import { useLoad } from "@/lib/useLoad";

function Posts({ title, rows, count, href, none }: { title: string; rows: EcampusPost[]; count: number; href: string; none: string }) {
  return (
    <section className={s.part}>
      <div className={s.sub}><h2>{title}</h2>{count > rows.length ? <Link href={href}>모두 보기<Icon name="next" size={18} /></Link> : null}</div>
      {rows.length ? <ul className={s.rows}>{rows.map((it) => <li key={it.id}><PostRow post={it} /></li>)}</ul> : <p className={s.none}>{none}</p>}
    </section>
  );
}

/** 이번 학기에 듣는 분반의 채팅방이 있을 때만 보인다. 받지 못해도 과목을 보는 데는 지장이 없다 */
function Room({ course: { courseNumber, section } }: { course: EcampusCourse }) {
  const chat = useLoad(getCourseChats).value?.find((it) => it.courseNumber === courseNumber && it.section === section);
  return chat ? <section className={s.part}><h2>과목 채팅방</h2><CourseRoom chat={chat} /></section> : null;
}

/** 과목 하나: 할 일, 채팅방, 공지, 자료 */
export default function CoursePage({ params }: { params: Promise<{ courseId: string }> }) {
  const { courseId } = use(params), { value, failure } = useLoad(useCallback(() => getEcampusCourse(courseId), [courseId]));
  if (failure) return <CourseFailed error={failure} title="과목을 찾지 못했어요" />;
  if (!value) return <CourseSkeleton />;
  const { course, hiddenInfo, todos, notices, noticeCount, materials, materialCount } = value, home = `${COURSES}/${courseId}`, about = aboutCourse(course, hiddenInfo);
  return (
    <div className={s.page}>
      <BackLink className={`${c.back} hit`} label="내 과목" home={COURSES} />
      <div className={s.head}><h1>{course.name}</h1><CourseAlarm course={course} /></div>
      {about ? <p className={s.about}>{about}</p> : null}
      <div className={s.cols}>
        <div>
          <section className={s.part}><h2>할 일</h2>{todos.length ? <Todos tasks={todos} /> : <p className={s.none}>과제나 영상이 올라오면 여기에 보여요.</p>}</section>
          {course.courseNumber && course.section ? <Room course={course} /> : null}
        </div>
        <div>
          <Posts title="공지" rows={notices} count={noticeCount} href={`${home}/notices`} none="공지가 올라오면 여기에 보여요." />
          <Posts title="자료" rows={materials} count={materialCount} href={`${home}/materials`} none="자료가 올라오면 여기에 보여요." />
          <p className={s.checked}>제출과 영상 시청은 집현캠퍼스에서 해요.</p>
        </div>
      </div>
    </div>
  );
}
