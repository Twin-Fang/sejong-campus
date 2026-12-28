import Link from "next/link";
import { ClubLogo } from "@/app/(app)/clubs/ClubLogo";
import { Face } from "@/components/Face";
import { Icon } from "@/components/Icon";
import { OfficialLogo } from "@/components/official/OfficialLogo";
import type { StudentNewsContent, StudentNewsHost } from "@/lib/api";
import { ACCOUNTS } from "@/lib/official";
import { hostName, hostRole, leftText, periodText } from "@/lib/studentNews";
import s from "./studentNews.module.css";

/** 올린 이름 앞의 그림. 동아리와 단체는 로고, 학생은 캐릭터다 */
export const HostFace = ({ host: { club, group, member } }: { host: StudentNewsHost }) => club ? <ClubLogo name={club.name} logo={club.logoUrl ? { url: club.logoUrl } : null} /> : group ? <OfficialLogo name={group.name} url={group.logoUrl} size={44} /> : <Face code={member?.avatar ?? null} photo={member?.photoUrl} size={44} icon="flag" />;

/** 언제, 어디서, 누가. 동아리면 동아리 화면으로, 단체면 공식 계정으로 간다 */
export function NewsFacts({ news, host }: { news: StudentNewsContent; host: StudentNewsHost }) {
  const left = leftText(news), path = host.club ? `/clubs/${host.club.id}` : host.group ? `${ACCOUNTS}/${host.group.id}` : null, by = <><HostFace host={host} /><span><b>{hostName(host)}</b><small>{hostRole(host)}</small></span></>;
  return (
    <>
      <dl className={s.facts}>
        <div><dt>언제</dt><dd>{periodText(news)}{left ? <small>{left}</small> : null}</dd></div>
        {news.place ? <div><dt>어디서</dt><dd>{news.place}</dd></div> : null}
      </dl>
      {path ? <Link href={path} className={s.host}>{by}<Icon name="next" size={20} /></Link> : <div className={s.host}>{by}</div>}
    </>
  );
}
