import Link from "next/link";
import type { ReactNode } from "react";
import ui from "@/components/ui.module.css";
import s from "./clubs.module.css";

/** 부원과 운영진이 채팅방과 명단으로 가는 버튼 */
export const MemberLinks = ({ clubId, children }: { clubId: string; children?: ReactNode }) => (
  <div className={s.acts}><Link href={`/clubs/${clubId}/rooms`} className={ui.btn}>채팅방</Link><Link href={`/clubs/${clubId}/members`} className={ui.btn}>부원</Link>{children}</div>
);
