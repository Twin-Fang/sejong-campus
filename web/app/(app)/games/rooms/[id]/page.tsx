import { Room } from "@/components/game/Room";

export default async function GameRoomPage({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  return <Room key={id} id={id} />;
}
