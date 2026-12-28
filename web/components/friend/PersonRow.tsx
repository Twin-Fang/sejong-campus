import Link from "next/link";
import type { ReactNode } from "react";
import { Face } from "@/components/Face";
import type { FeedMember } from "@/lib/api";
import s from "./friend.module.css";

/** "컴퓨터공학과 · 23학번" */
export const aboutPerson = ({ major, admissionYear }: FeedMember) => [major, admissionYear && `${admissionYear}학번`].filter(Boolean).join(" · ");

/** 학생 한 명. 오른쪽에 할 일을 둔다. linked면 이름을 눌러 프로필을 연다 */
export const PersonRow = ({ person, linked = false, children }: { person: FeedMember; linked?: boolean; children?: ReactNode }) => (
  <div className={s.person}><Face code={person.avatar} photo={person.photoUrl} size={48} /><span><strong>{linked ? <Link href={`/members/${person.memberId}`}>{person.name}</Link> : person.name}</strong><small>{aboutPerson(person)}</small></span>{children}</div>
);
