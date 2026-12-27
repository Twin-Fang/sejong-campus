import Link from "next/link";
import { Icon } from "@/components/Icon";
import { getMyOfficials } from "@/lib/api";
import { ACCOUNTS } from "@/lib/official";
import { useLoad } from "@/lib/useLoad";
import { OfficialLogo } from "./OfficialLogo";
import s from "./official.module.css";

/** 맡은 계정으로 가는 줄. 맡은 단체가 없으면 보이지 않는다 */
export function MyOfficials() {
  const { value } = useLoad(getMyOfficials), [first] = value ?? [];
  if (!first) return null;
  return <Link href={ACCOUNTS} className={s.row}><OfficialLogo name={first.name} url={first.logoUrl} size={44} /><span><b>맡은 계정</b><small>{value!.length > 1 ? `${first.name} 외 ${value!.length - 1}개` : first.name}</small></span><Icon name="next" size={20} /></Link>;
}
