import { AuthShell } from "@/components/AuthShell";
import { ScreenAnalytics } from "@/components/ScreenAnalytics";

export default function AuthLayout({ children }: { children: React.ReactNode }) {
  return <AuthShell>{children}<ScreenAnalytics /></AuthShell>;
}
