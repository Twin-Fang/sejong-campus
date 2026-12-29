import type { Metadata } from "next";
import { Room } from "@/components/quiz/Room";
import { getQuizRoom } from "@/lib/api";

type Props = { params: Promise<{ id: string }> };

/** 링크 미리보기. 문제와 정답은 넣지 않는다. 닫혔거나 받지 못하면 서비스의 기본 미리보기다 */
export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const room = await getQuizRoom((await params).id, false).catch(() => null);
  if (!room || room.phase === "CLOSED") return {};
  return { title: `${room.name} - 세종캠퍼스 퀴즈`, description: `${room.questionCount}문제를 한 문제씩 함께 풀어요` };
}

export default async function QuizRoomPage({ params }: Props) {
  const { id } = await params;
  return <Room key={id} id={id} />;
}
