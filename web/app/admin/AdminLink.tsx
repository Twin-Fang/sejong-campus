import Link from "next/link";
import { use, type ComponentProps } from "react";
import { canOpen } from "./AdminNav";
import { AdminMeContext } from "./adminMe";

/** 열 수 없는 관리자 화면으로 가는 링크는 글자만 보인다 */
export function AdminLink({ href, children, className, ...rest }: ComponentProps<typeof Link>) {
  const me = use(AdminMeContext);
  if (typeof href === "string" && href.startsWith("/admin") && !canOpen(me, href.split("?")[0])) return <span className={className}>{children}</span>;
  return <Link href={href} className={className} {...rest}>{children}</Link>;
}
