import Link from "next/link";
import { Avatar } from "@/components/Avatar";
import { Icon } from "@/components/Icon";
import type { AvatarCode, StudyGroup, StudyGroupBy, StudyGroupRanking, StudyRank, StudyRanking } from "@/lib/api";
import { useMe } from "@/lib/me";
import { studyTime } from "@/lib/studyTimer";
import s from "./studyTimer.module.css";

/** 이름이 옆에 있어 화면 낭독기는 그림을 읽지 않는다 */
const Face = ({ avatar, photoUrl, size }: { avatar: AvatarCode; photoUrl: string | null; size: number }) => <span className={s.face} aria-hidden="true"><Avatar code={avatar} photo={photoUrl} size={size} /></span>;
export function MyFace({ size }: { size: number }) {
  const me = useMe();
  return <Face avatar={me.avatar} photoUrl={me.photoUrl} size={size} />;
}
export const Trio = () => <div className={s.trio}><Face avatar="E" photoUrl={null} size={72} /><MyFace size={112} /><Face avatar="O" photoUrl={null} size={72} /></div>;

const Mine = ({ label, rank, seconds, none }: { label: string; rank?: number | null; seconds?: number; none?: string }) => <p className={s.mine}><span className={s.sub}>{label}</span><strong>{rank ? <><b>{rank}위</b> · {studyTime(seconds!)}</> : none}</strong></p>;
const mark = (mine: boolean) => (mine ? "" : undefined);

/** 학생 순위. 친구끼리가 아니면 학과와 학번을 함께 보인다 */
export function StudentBoard({ ranking: { entries, me, excluded }, friends }: { ranking: StudyRanking; friends: boolean }) {
  const about = ({ major, admissionYear }: StudyRank) => (friends ? [] : [major, admissionYear && `${admissionYear}학번`].filter(Boolean));
  return (
    <>
      <ol className={s.podium}>
        {entries.slice(0, 3).map((it, i) => <li key={i} data-mine={mark(it.mine)}><Face {...it} size={i ? 68 : 104} /><b>{it.rank}</b><strong>{it.name}</strong>{about(it).map((text) => <small key={text}>{text}</small>)}<em>{studyTime(it.seconds)}</em></li>)}
      </ol>
      <Mine label="내 순위" rank={me?.rank} seconds={me?.seconds} none={excluded ? "지금은 보이지 않아요" : "아직 0분이에요"} />
      <ol start={4}>{entries.slice(3).map((it, i) => <li key={i} className={s.line} data-mine={mark(it.mine)}><i>{it.rank}</i><Face {...it} size={36} /><span>{it.name}{about(it).length ? <small>{about(it).join(" · ")}</small> : null}</span><em>{studyTime(it.seconds)}</em></li>)}</ol>
      {friends && entries.length < 3 ? <div className={s.friends}><p>친구가 참여하면 함께 견줄 수 있어요</p><Link href="/friends" className={s.link}>친구 찾기<Icon name="next" size={16} /></Link></div> : null}
    </>
  );
}

const studied = (count: number) => `${count}명이 공부했어요`;

/** 학과끼리, 학년끼리 순위. 우리 학과나 학년이 사람이 모자라 빠졌으면 몇 명인지 알린다 */
export function GroupBoard({ ranking: { entries, mine, requiredCount }, by }: { ranking: StudyGroupRanking; by: StudyGroupBy }) {
  const majors = by === "MAJOR";
  return (
    <>
      <p className={s.sub}>공부한 학생의 한 사람 평균 시간이에요</p>
      {majors ? <ol className={s.tops}>{entries.slice(0, 3).map((it) => <li key={it.name} data-mine={mark(it.mine)}><i>{it.rank}</i><div><strong>{it.name}</strong><p><em>{studyTime(it.averageSeconds)}</em><small>{studied(it.studentCount)}</small></p></div></li>)}</ol> : <Grades entries={entries} />}
      {mine && !mine.rank ? <p className={`${s.sub} ${s.short}`}><strong>{mine.studentCount ? `우리 ${majors ? "학과는" : "학년은"} ${studied(mine.studentCount)}` : `우리 ${majors ? "학과" : "학년"}의 첫 기록을 남겨 보세요`}</strong>{requiredCount}명이 되면 순위에 올라가요</p>
        : mine && majors ? <Mine label="우리 학과" rank={mine.rank} seconds={mine.averageSeconds} /> : null}
      {majors ? <ol start={4}>{entries.slice(3).map((it) => <li key={it.name} className={s.line} data-mine={mark(it.mine)}><i>{it.rank}</i><span>{it.name}<small>{studied(it.studentCount)}</small></span><em>{studyTime(it.averageSeconds)}</em></li>)}</ol> : null}
    </>
  );
}

/** 막대의 길이는 1위의 평균에 견준 것이다 */
const Grades = ({ entries }: { entries: StudyGroup[] }) => (
  <ol className={s.grades}>
    {entries.map((it) => <li key={it.name} data-mine={mark(it.mine)}><i>{it.rank}</i><div><p><strong>{it.name}</strong><em>{studyTime(it.averageSeconds)}</em></p><u style={{ width: `${(it.averageSeconds / entries[0].averageSeconds) * 100}%` }} /><small>{studied(it.studentCount)}</small></div></li>)}
  </ol>
);
