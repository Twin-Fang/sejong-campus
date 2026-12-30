import { createContext, use } from "react";
import type { AdminPermission } from "@/lib/adminPermissions";
import type { AdminMe } from "@/lib/api";

export const AdminMeContext = createContext<AdminMe | null>(null);

/** can은 하나라도 켜져 있으면 참이다. 최고 관리자는 모든 권한이 있다 */
export function useAdmin() {
  const me = use(AdminMeContext);
  const can = (...keys: AdminPermission[]) => !!me && keys.some((key) => me.permissions.includes(key));
  return { owner: !!me?.owner, emergency: !!me?.emergency, can };
}
