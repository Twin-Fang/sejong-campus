import type { ReactNode } from "react";
import { BackLink } from "@/components/BackLink";
import r from "./review.module.css";
import s from "./courseReview.module.css";

/** 강의평 화면의 머리줄. 왼쪽에 뒤로, 가운데에 화면 이름이 온다. */
export const ReviewTop = ({ children }: { children: ReactNode }) => <header className={s.top}><BackLink className={`${r.back} hit`} /><h1>{children}</h1></header>;
