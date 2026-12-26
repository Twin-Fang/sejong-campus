/* eslint-disable @next/next/no-img-element -- 파일 서버가 주는 그림이라 Next 이미지 서버를 거치지 않는다 */
import type { ReactNode } from "react";
import s from "./emoticon.module.css";

/** 묶음의 대표 그림. 이름은 옆에 적혀 있어 따로 읽지 않는다 */
export const Cover = ({ url, children }: { url?: string | null; children?: ReactNode }) => <span className={s.cover}>{url ? <img src={url} alt="" width={160} height={160} loading="lazy" /> : null}{children}</span>;
