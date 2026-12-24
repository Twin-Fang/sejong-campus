import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { FactsSkeleton, Skeleton, THREE, Waiting } from "@/components/Skeleton";
import s from "./clubs.module.css";

/** 동아리 소개 */
export function ClubSkeleton() {
  return (
    <div className={s.page} aria-busy="true">
      <BackLink className={`${c.back} hit`} />
      <Waiting>
        <div className={s.name}><Skeleton w="64px" h="64px" radius="full" /><div style={{ flex: 1 }}><h1><Skeleton w="50%" /></h1><p><Skeleton w="9em" /></p></div></div>
        <p className={s.lead}><Skeleton /><Skeleton w="50%" /></p>
        <section className={s.section}><h2><Skeleton w="6em" /></h2><p className={s.text}><Skeleton /><Skeleton /><Skeleton w="70%" /></p><FactsSkeleton className={s.facts} count={4} /></section>
      </Waiting>
    </div>
  );
}

/** 묶음마다 줄이 있는 화면(내 동아리, 동아리 관리). 내 동아리는 탭이라 뒤로 단추가 없고 줄 앞에 로고가 있다 */
export function ClubRowsSkeleton({ mine }: { mine?: boolean }) {
  return (
    <div className={s.page} aria-busy="true">
      {mine ? null : <BackLink className={`${c.back} hit`} />}
      <Waiting>
        <h1 className={mine ? s.title : undefined}><Skeleton w="6em" /></h1>
        {[0, 1].map((section) => (
          <section key={section} className={s.section}>
            <h2><Skeleton w="7em" /></h2>
            <ul className={s.rows}>
              {THREE.map((i) => <li key={i}><div className={s.club}>{mine ? <Skeleton w="48px" h="48px" radius="full" /> : null}<span style={{ flex: 1 }}><strong><Skeleton w="45%" /></strong><small><Skeleton w="65%" /></small></span></div></li>)}
            </ul>
          </section>
        ))}
      </Waiting>
    </div>
  );
}
