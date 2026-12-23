import type { Metadata } from "next";
import { AdminTheme } from "./AdminTheme";
import { AdminShell } from "./AdminShell";

export const metadata: Metadata = { title: "세종캠퍼스 관리자", robots: { index: false, follow: false } };

export default function AdminLayout({ children }: { children: React.ReactNode }) {
  return <AdminTheme><AdminShell>{children}</AdminShell></AdminTheme>;
}
