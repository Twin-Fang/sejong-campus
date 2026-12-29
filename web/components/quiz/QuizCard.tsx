import Link from "next/link";
import g from "@/components/game/game.module.css";
import type { ChatQuiz } from "@/lib/api";
import { quizRoomPath } from "@/lib/quiz";

/** 채팅방에 보낸 퀴즈. 방이면 들어가는 버튼을, 결과면 1위부터 3위까지를 보인다 */
export function QuizCard({ quiz: { roomId, name, questionCount, nicknameAllowed, round, title, detail } }: { quiz: ChatQuiz }) {
  return (
    <div className={g.card}>
      <div>
        <small>{round === null ? "퀴즈 방" : `${name} 결과`} · {questionCount}문제</small>
        <b>{round === null ? name : title}</b>
        <small>{round === null ? (nicknameAllowed ? "별명으로도 함께할 수 있어요" : "실명으로 함께해요") : detail}</small>
        {round === null ? <Link href={quizRoomPath(roomId)}>함께 풀기</Link> : null}
      </div>
    </div>
  );
}
