"use client";

import { Paper } from "@mantine/core";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { createAdminEmoticonPack, type AdminEmoticonPackInput } from "@/lib/api";
import { toast, toastError } from "@/lib/toast";
import { AdminLink as Link } from "../../AdminLink";
import s from "../../members/members.module.css";
import { useFail } from "../../useLoad";
import { PackForm } from "../PackForm";

export default function NewEmoticonPackPage() {
  const router = useRouter(), fail = useFail(), [busy, setBusy] = useState(false);
  async function create(body: AdminEmoticonPackInput) {
    setBusy(true);
    try {
      const { id } = await createAdminEmoticonPack(body);
      toast("이모티콘을 공개했어요");
      router.replace(`/admin/emoticons/${id}`);
    } catch (err) {
      const message = fail(err, "지금은 만들지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      if (message) toastError(message);
      setBusy(false);
    }
  }
  return (
    <>
      <Link href="/admin/emoticons" className={s.back}>이모티콘 목록</Link>
      <div className={s.head}><h1>이모티콘 만들기</h1></div>
      <Paper withBorder component="section" className={s.panel}><PackForm busy={busy} onSave={(body) => void create(body)} /></Paper>
    </>
  );
}
