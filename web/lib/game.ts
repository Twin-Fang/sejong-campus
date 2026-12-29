import type { FoodCategory, GameFoods, GameResult, GameSetup, GameType, LunchSetup, ReelFood, WheelItem } from "./api";

export const GAMES = "/games";
export const GAME_TYPES: GameType[] = ["LUNCH", "LADDER", "WHEEL"];
export const GAME_INFO: Record<GameType, { name: string; short: string; about: string; path: string; run: string; again: string }> = {
  LUNCH: { name: "점심 메뉴 추천", short: "점심 메뉴", about: "오늘 먹을 것을 하나 골라 줘요", path: `${GAMES}/lunch`, run: "돌리기", again: "다시 돌리기" },
  LADDER: { name: "사다리 타기", short: "사다리", about: "사람과 결과를 적고 타요", path: `${GAMES}/ladder`, run: "사다리 타기", again: "다시 타기" },
  WHEEL: { name: "룰렛", short: "룰렛", about: "항목을 적고 돌려요", path: `${GAMES}/wheel`, run: "돌리기", again: "다시 돌리기" },
};
export const roomPath = (id: string) => `${GAMES}/rooms/${id}`;
/** 화면이 움직이는 시간. 서버의 GameType과 같다 */
export const SPINNING_MS: Record<GameType, number> = { LUNCH: 3000, LADDER: 3900, WHEEL: 4600 };

export const PASS = "통과", MIN_CHOICES = 2, MAX_PEOPLE = 8, MAX_ITEMS = 12, MAX_WEIGHT = 9;
export const NAME_LENGTH = 6, ITEM_LENGTH = 12, OUTCOME_LENGTH = 10;

export const MONEY_NOTE = "금액이나 크레딧은 걸 수 없어요.", MONEY_FOUND = "금액이나 크레딧은 적을 수 없어요. 누가 살지만 정해 주세요.";
/** 돈이나 크레딧을 걸지 못하게 금액으로 읽히는 글을 찾는다. 서버의 MoneyText와 같다 */
export const isMoney = (text: string) => /\d[\d,.]*\s*(원|천|만|달러)|[십백천만억]\s*원|크레딧|크래딧|₩|\$/.test(text.normalize("NFKC"));
export const isUsable = (texts: string[]) => texts.length >= MIN_CHOICES && texts.every((it) => it.trim() && !isMoney(it));

/** 혼자 할 때의 사다리는 사람도 적는다 */
export type SoloSetup = GameSetup & { names: string[] };
export const EMPTY_LUNCH: LunchSetup = { cafeteria: false, excludedCategoryIds: [], excludedNames: [] };
// 이 화면을 떠났다 돌아와도, 방을 만들 때도 적은 것을 이어 쓴다. 새로 고치면 처음 값이다
let solo: SoloSetup = {
  lunch: EMPTY_LUNCH, names: ["1번", "2번", "3번", "4번"], ladder: { outcomes: ["커피 사기", PASS, PASS, PASS] },
  wheel: { people: false, items: ["떡볶이", "마라탕", "초밥", "돈가스", "국밥"].map((name) => ({ name, weight: 1 })) },
};
export const getSolo = () => solo;
export const setSolo = (next: SoloSetup) => { solo = next; };

/** 고르는 음식의 묶음. 음식 종류이거나 교내 식당이다 */
export type FoodGroup = { key: string; name: string; foods: ReelFood[] };
export function groupFoods(source: { foods: GameFoods } | { menus: ReelFood[] }): FoodGroup[] {
  if ("menus" in source) return [...new Set(source.menus.map((it) => it.detail))].map((name) => ({ key: name, name, foods: source.menus.filter((it) => it.detail === name) }));
  const { categories, foods } = source.foods;
  return categories.map(({ id, name, tone }: FoodCategory) => ({ key: id, name, foods: foods.filter((it) => it.categoryId === id).map(({ name: food, art, imageUrl }) => ({ name: food, detail: name, art, imageUrl, tone })) }));
}
/** 묶음에서 하나라도 고르고 있는지 */
export const isGroupOn = (group: FoodGroup, lunch: LunchSetup) => (lunch.cafeteria ? group.foods.some((it) => !lunch.excludedNames.includes(it.name)) : !lunch.excludedCategoryIds.includes(group.key));
export const candidatesOf = (groups: FoodGroup[], lunch: LunchSetup) => groups.filter((it) => isGroupOn(it, lunch)).flatMap((it) => it.foods).filter((it) => !lunch.excludedNames.includes(it.name));
/** 묶음을 켜고 끈다. 식당은 번호가 없어서 그 식당의 메뉴를 모두 뺀다 */
export function switchGroups(groups: FoodGroup[], lunch: LunchSetup, on: boolean): LunchSetup {
  const names = groups.flatMap((it) => it.foods.map((food) => food.name)), keys = groups.map((it) => it.key);
  if (lunch.cafeteria) return { ...lunch, excludedNames: [...lunch.excludedNames.filter((it) => !names.includes(it)), ...(on ? [] : names)] };
  return { ...lunch, excludedCategoryIds: [...lunch.excludedCategoryIds.filter((it) => !keys.includes(it)), ...(on ? [] : keys)] };
}

// 혼자 하는 게임의 결과는 이 화면에서 정하고 서버에 보내지 않는다. 정하는 방법은 서버의 GameDealer와 같다
const REEL_SIZE = 32, REEL_INDEX = 30, LADDER_ROWS = 9;
const random = () => crypto.getRandomValues(new Uint32Array(1))[0] / 2 ** 32;
const pick = (size: number) => Math.floor(random() * size);
function shuffle<T>(items: T[]): T[] {
  const mixed = [...items];
  for (let i = mixed.length - 1; i > 0; i--) { const j = pick(i + 1); [mixed[i], mixed[j]] = [mixed[j], mixed[i]]; }
  return mixed;
}
const NONE = { lunch: null, ladder: null, wheel: null };

export function dealLunch(foods: ReelFood[]): GameResult {
  const order = shuffle(foods), index = pick(order.length), { name, detail } = order[index];
  const offset = (((index - REEL_INDEX) % order.length) + order.length) % order.length;
  return { ...NONE, title: name, detail, lunch: { reel: Array.from({ length: REEL_SIZE }, (_, i) => order[(i + offset) % order.length]), index: REEL_INDEX } };
}
export function dealWheel(items: WheelItem[]): GameResult {
  let left = pick(items.reduce((sum, it) => sum + it.weight, 0)), index = 0;
  while (left >= items[index].weight) left -= items[index++].weight;
  return { ...NONE, title: items[index].name, detail: "", wheel: { items, index, at: 0.18 + random() * 0.64 } };
}
export function dealLadder(names: string[], outcomes: string[]): GameResult {
  const gaps = names.length - 1;
  let rungs: [number, number][];
  do {
    rungs = [];
    for (let row = 0; row < LADDER_ROWS; row++) for (let column = 0; column < gaps; column++) {
      if (!hasRung(rungs, row, column - 1) && random() < (gaps === 1 ? 0.6 : 0.45)) rungs.push([row, column]);
    }
  } while (!Array.from({ length: gaps }, (_, i) => i).every((column) => rungs.some((it) => it[1] === column)));
  const placed = shuffle(outcomes), ends = names.map((_, i) => ladderPath(rungs, i).at(-1)!.column);
  const hits = names.map((_, i) => i).filter((i) => placed[ends[i]] !== PASS), first = hits[0] ?? 0;
  return { ...NONE, title: names[first], detail: placed[ends[first]] + (hits.length > 1 ? ` 외 ${hits.length - 1}명` : ""), ladder: { names, rungs, outcomes: placed, ends } };
}
const hasRung = (rungs: [number, number][], row: number, column: number) => rungs.some((it) => it[0] === row && it[1] === column);
/** 사다리를 타는 길의 꺾이는 곳. row는 위에서부터의 높이(0~10)다 */
export function ladderPath(rungs: [number, number][], start: number): { column: number; row: number }[] {
  const path = [{ column: start, row: 0 }];
  let column = start;
  for (let row = 0; row < LADDER_ROWS; row++) {
    const step = hasRung(rungs, row, column) ? 1 : hasRung(rungs, row, column - 1) ? -1 : 0;
    if (!step) continue;
    path.push({ column, row: row + 1 }, { column: column + step, row: row + 1 });
    column += step;
  }
  return [...path, { column, row: LADDER_ROWS + 1 }];
}
export const outcomesFor = (count: number, outcomes: string[]) => Array.from({ length: count }, (_, i) => outcomes[i] ?? PASS);
/** 결과 한 줄: "나래 · 커피 사기". 음식의 종류는 적지 않는다 */
export const resultLine = ({ game, title, detail }: { game: GameType; title: string; detail: string | null }) => (game === "LADDER" ? `${title} · ${detail}` : title);

const NICKNAME = "sejong-game-nickname";
/** 방에서 쓸 이름의 처음 값. 전에 쓴 이름이 없으면 성을 뺀 이름이다 */
export const firstNickname = (name: string, length = NAME_LENGTH) => (localStorage.getItem(NICKNAME) ?? (name.length > 1 ? name.slice(1) : name)).slice(0, length);
export const keepNickname = (nickname: string) => localStorage.setItem(NICKNAME, nickname);
