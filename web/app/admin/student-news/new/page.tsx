"use client";

import { EMPTY } from "@/components/studentNews/draft";
import { StudentNewsAdminForm } from "../Form";

export default function NewStudentNewsAdminPage() {
  return <StudentNewsAdminForm first={EMPTY} self="세종캠퍼스" />;
}
