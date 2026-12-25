import type { ReactNode } from "react";
import { Face } from "@/components/Face";
import type { Person } from "@/lib/api";
import s from "./friend.module.css";

/** "컴퓨터공학과 · 23학번" */
export const aboutPerson = ({ major, admissionYear }: Person) => [major, admissionYear && `${admissionYear}학번`].filter(Boolean).join(" · ");

/** 학생 한 명. 오른쪽에 할 일을 둔다 */
export const PersonRow = ({ person, children }: { person: Person; children?: ReactNode }) => (
  <div className={s.person}><Face code={person.avatar} size={48} /><span><strong>{person.name}</strong><small>{aboutPerson(person)}</small></span>{children}</div>
);
