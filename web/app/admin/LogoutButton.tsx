"use client";

import { Button } from "@mantine/core";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { adminLogout, ApiError } from "@/lib/api";
import { markSignedOut } from "@/lib/signOut";
import { toastError } from "@/lib/toast";

export function LogoutButton() {
  const router = useRouter();
  const [busy, setBusy] = useState(false);
  async function click() {
    setBusy(true);
    try {
      await adminLogout();
      markSignedOut();
      router.replace("/admin/login");
    } catch (err) {
      // 이미 로그인이 풀렸으면 그대로 내보낸다
      if (err instanceof ApiError && err.status === 401) {
        markSignedOut();
        return router.replace("/admin/login");
      }
      toastError(err instanceof ApiError ? err.message : "지금은 로그아웃하지 못했어요. 잠시 뒤 다시 시도해 주세요.");
      setBusy(false);
    }
  }
  return <Button variant="subtle" color="gray" size="compact-md" disabled={busy} onClick={click}>로그아웃</Button>;
}
