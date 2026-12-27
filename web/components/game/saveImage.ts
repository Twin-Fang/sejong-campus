import type { GameResult, GameType } from "@/lib/api";
import { GAME_INFO } from "@/lib/game";
import { toast, toastError } from "@/lib/toast";

const WIDTH = 1080, MARGIN = 88, ROW = 84, COLORS: Record<GameType, string> = { LUNCH: "#fdefb9", LADDER: "#cfe0fa", WHEEL: "#efeafe" };

/** 결과를 그림으로 그려 내려받는다. room은 같이 하는 방의 이름과 몇 번째인지다 */
export function saveResult(game: GameType, result: GameResult, room?: { name: string; number: number }) {
  const { ladder } = result, height = 760 + (ladder ? ladder.names.length * ROW : 0), canvas = document.createElement("canvas"), pen = canvas.getContext("2d")!;
  canvas.width = WIDTH;
  canvas.height = height;
  pen.fillStyle = COLORS[game];
  pen.fillRect(0, 0, WIDTH, height);
  const family = getComputedStyle(document.body).fontFamily;
  const write = (text: string, y: number, size: number, weight: number, color = "#1a1c20", x = MARGIN, align: CanvasTextAlign = "left") => {
    pen.fillStyle = color;
    pen.textAlign = align;
    // 긴 글은 줄여서 한 줄에 담는다
    for (let fit = size; fit > 20; fit -= 2) { pen.font = `${weight} ${fit}px ${family}`; if (pen.measureText(text).width <= WIDTH - MARGIN * 2) break; }
    pen.fillText(text, x, y);
  };
  write(GAME_INFO[game].name + (room ? ` · ${room.number}번째 결과` : ""), 150, 44, 700, "#4a4f57");
  if (room) write(room.name, 216, 40, 600, "#4a4f57");
  write(result.title, 400, 128, 800);
  if (result.detail) write(result.detail, 490, 56, 700, "#c3002f");
  ladder?.names.forEach((name, i) => {
    const y = 600 + i * ROW;
    write(name, y, 44, 700);
    write(ladder.outcomes[ladder.ends[i]], y, 44, 600, "#4a4f57", WIDTH - MARGIN, "right");
  });
  write("세종캠퍼스 미니게임", height - 80, 38, 700, "#4a4f57");
  canvas.toBlob((blob) => {
    if (!blob) return toastError("그림을 만들지 못했어요. 다시 시도해 주세요.");
    const link = document.createElement("a");
    link.href = URL.createObjectURL(blob);
    link.download = `${GAME_INFO[game].name}.png`;
    link.click();
    setTimeout(() => URL.revokeObjectURL(link.href), 1000);
    toast("결과를 이미지로 저장했어요");
  }, "image/png");
}
