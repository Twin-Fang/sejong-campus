import { notFound } from "next/navigation";
import { SoloGame } from "@/components/game/SoloGame";
import { GAME_INFO, GAME_TYPES } from "@/lib/game";

export default async function GamePage({ params }: { params: Promise<{ game: string }> }) {
  const { game: name } = await params, game = GAME_TYPES.find((it) => GAME_INFO[it].path.endsWith(`/${name}`));
  if (!game) notFound();
  return <SoloGame key={game} game={game} />;
}
