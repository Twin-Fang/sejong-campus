import Link from "next/link";
import { studentNewsPosterUrl, type StudentNews } from "@/lib/api";
import { hasEnded, hasStarted, hostName, NEWS, shortText } from "@/lib/studentNews";
import { Poster } from "./Poster";
import s from "./studentNews.module.css";

/** 목록과 홈의 포스터 하나 */
export const NewsCell = ({ news }: { news: StudentNews }) => (
  <Link href={`${NEWS}/${news.id}`} className={s.cell}>
    <Poster src={studentNewsPosterUrl(news.id, news.posterIds[0])} alt="" />
    <em data-hot={hasStarted(news) && !hasEnded(news) ? "" : undefined}>{shortText(news)}</em>
    <b>{news.title}</b>
    <small>{hostName(news.host)}</small>
  </Link>
);
