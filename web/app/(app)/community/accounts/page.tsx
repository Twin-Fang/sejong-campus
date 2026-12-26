"use client";

import Link from "next/link";
import { BackLink } from "@/components/BackLink";
import c from "@/components/community/community.module.css";
import { Icon } from "@/components/Icon";
import { OfficialLogo } from "@/components/official/OfficialLogo";
import s from "@/components/official/official.module.css";
import { Skeleton, THREE, Waiting } from "@/components/Skeleton";
import { SectionFailed } from "@/components/state/AppStates";
import { getMyOfficials } from "@/lib/api";
import { ACCOUNTS } from "@/lib/official";
import { useLoad } from "@/lib/useLoad";
import { FEED } from "../service";

/** 내가 맡은 공식 계정 */
export default function MyAccountsPage() {
  const { value, error, retry } = useLoad(getMyOfficials);
  return (
    <div className={s.list}>
      <BackLink className={`${c.back} hit`} home={FEED} />
      {error ? <SectionFailed message={`맡은 계정을 불러오지 못했어요. ${error}`} onRetry={retry} /> : value ? (
        <>
          <h1>{value.length ? `${value.length}개를 맡고 있어요` : "맡은 계정이 아직 없어요"}</h1>
          <p>{value.length ? "글을 올릴 때 내 이름과 단체 이름 가운데 골라요." : "단체의 대표가 운영자로 넣거나 동아리의 운영진이 되면 여기에 보여요."}</p>
          <ul className={s.rows}>{value.map((it) => <li key={it.id}><Link href={`${ACCOUNTS}/${it.id}`} className={s.row}><OfficialLogo name={it.name} url={it.logoUrl} size={48} /><span><b>{it.name}</b><small>{it.role}{it.open ? "" : it.deleted ? " · 닫혔어요" : " · 멈춰 있어요"}</small></span><Icon name="next" size={20} /></Link></li>)}</ul>
          {value.length ? <p className={c.none}>역할이 바뀌어도 내 계정과 내 이름으로 올린 글은 그대로예요.</p> : null}
        </>
      ) : <Waiting><h1><Skeleton w="8em" /></h1><ul className={s.rows}>{THREE.map((i) => <li key={i} className={s.row}><Skeleton w="48px" h="48px" radius="full" /><span><b><Skeleton w="6em" /></b><small><Skeleton w="3em" /></small></span></li>)}</ul></Waiting>}
    </div>
  );
}
