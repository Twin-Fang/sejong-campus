import Link from "next/link";
import ui from "@/components/ui.module.css";
import s from "./clubs.module.css";

const PLACES = [["notices", "공지"], ["events", "행사"], ["polls", "투표"], ["rooms", "채팅방"], ["members", "부원"], ["roster/me", "내 명부"]];

/** 부원과 운영진이 동아리의 다른 화면으로 가는 버튼 */
export const MemberLinks = ({ clubId, managed }: { clubId: string; managed: boolean }) => (
  <nav className={s.acts} aria-label="동아리 메뉴">
    {managed ? <Link href={`/clubs/${clubId}/manage`} className={ui.btn}>동아리 관리하기</Link> : null}
    {PLACES.map(([path, label]) => <Link key={path} href={`/clubs/${clubId}/${path}`} className={ui.btn}>{label}</Link>)}
  </nav>
);
