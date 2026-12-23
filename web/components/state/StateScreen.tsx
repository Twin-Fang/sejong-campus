import type { ReactNode } from "react";
import { SolidArt } from "./SolidArt";
import type { SolidName } from "./solidScenes";
import s from "./StateScreen.module.css";

type Props = {
  art: SolidName;
  title: string;
  desc: string;
  /** 주 버튼 하나. 휴대폰에서는 화면 아래에 붙는다 */
  main: ReactNode;
  links?: ReactNode;
  /** 아래 탭이 있는 화면이면 버튼을 탭 위에 둔다 */
  tabs?: boolean;
};

/** 빈 화면, 못 찾음, 오류: 그림, 제목, 설명, 버튼을 가운데 한 줄로 놓는다. */
export function StateScreen({ art, title, desc, main, links, tabs }: Props) {
  return (
    <div className={s.root} data-tabs={tabs ? "" : undefined}>
      <SolidArt name={art} className={s.art} />
      <h1 className={s.title}>{title}</h1>
      <p className={s.desc}>{desc}</p>
      <div className={s.acts}>
        {main}
        {links ? <div className={s.links}>{links}</div> : null}
      </div>
    </div>
  );
}
