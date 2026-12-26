import type { ReactNode } from "react";
import type { ReelFood } from "@/lib/api";
import s from "./game.module.css";

const Bowl = ({ soup, children }: { soup: string; children: ReactNode }) => <><path d="M10 46h80c0 26-16 40-40 40S10 72 10 46Z" fill="#fff" stroke="#d5d9df" strokeWidth="2" /><ellipse cx="50" cy="46" rx="40" ry="14" fill={soup} />{children}</>;
const Dish = ({ children }: { children: ReactNode }) => <><ellipse cx="50" cy="60" rx="44" ry="24" fill="#fff" stroke="#d5d9df" strokeWidth="2" /><ellipse cx="50" cy="58" rx="34" ry="16" fill="#f3f4f5" />{children}</>;

/** 음식 그림. 이름은 서버의 game_food.art와 같다 */
const ARTS: Record<string, ReactNode> = {
  BIBIMBAP: <Bowl soup="#fff7e0"><path d="M50 46 20 40a32 11 0 0 1 24-7Z" fill="#4d8f5e" /><path d="M50 46 48 33a34 12 0 0 1 28 5Z" fill="#e2603a" /><path d="M50 46 82 44a32 12 0 0 1-22 13Z" fill="#7a5a43" /><path d="M50 46 44 59a34 12 0 0 1-25-9Z" fill="#f2b632" /><ellipse cx="50" cy="45" rx="13" ry="7" fill="#fff" /><ellipse cx="50" cy="44" rx="6" ry="4" fill="#f5a300" /></Bowl>,
  JEYUK: <Bowl soup="#fff7e0"><g fill="#c8431f"><ellipse cx="38" cy="44" rx="13" ry="7" /><ellipse cx="58" cy="41" rx="15" ry="7" /><ellipse cx="52" cy="51" rx="13" ry="6" /></g><g fill="#7db05a"><rect x="44" y="38" width="8" height="3" rx="1.5" /><rect x="60" y="46" width="8" height="3" rx="1.5" /><rect x="34" y="47" width="7" height="3" rx="1.5" /></g></Bowl>,
  GUKBAP: <Bowl soup="#e9d9bd"><g fill="#a8785a"><ellipse cx="38" cy="45" rx="9" ry="4" /><ellipse cx="60" cy="49" rx="10" ry="4" /></g><g fill="#6fa757"><circle cx="50" cy="42" r="3" /><circle cx="57" cy="41" r="2.5" /><circle cx="45" cy="50" r="2.5" /></g><path d="M36 26q-5-6 0-12M50 24q-5-6 0-12M64 26q-5-6 0-12" fill="none" stroke="#c3c8cf" strokeWidth="3" strokeLinecap="round" /></Bowl>,
  KIMCHI_STEW: <Bowl soup="#c8431f"><g fill="#fff"><rect x="32" y="40" width="13" height="8" rx="1.5" /><rect x="54" y="45" width="13" height="8" rx="1.5" /></g><g fill="#e98a5b"><ellipse cx="54" cy="39" rx="9" ry="4" /><ellipse cx="42" cy="52" rx="9" ry="4" /></g><g fill="#6fa757"><circle cx="48" cy="45" r="2.5" /><circle cx="69" cy="42" r="2.5" /></g></Bowl>,
  SOYBEAN_STEW: <Bowl soup="#b98645"><g fill="#fff3d6"><rect x="34" y="39" width="13" height="8" rx="1.5" /><rect x="52" y="46" width="13" height="8" rx="1.5" /></g><g fill="#7db05a"><circle cx="58" cy="40" r="5" /><circle cx="38" cy="52" r="4.5" /></g><g fill="#d8edc6"><circle cx="58" cy="40" r="3" /><circle cx="38" cy="52" r="2.5" /></g></Bowl>,
  TTEOKBOKKI: <Dish><ellipse cx="50" cy="57" rx="31" ry="14" fill="#d9391e" /><g fill="#fbe3cf"><rect x="26" y="50" width="22" height="8" rx="4" transform="rotate(-14 37 54)" /><rect x="48" y="46" width="22" height="8" rx="4" transform="rotate(12 59 50)" /><rect x="38" y="60" width="22" height="8" rx="4" transform="rotate(-6 49 64)" /></g></Dish>,
  GIMBAP: <Dish><g stroke="#2f3a33" strokeWidth="3.5" fill="#fff"><circle cx="30" cy="56" r="10" /><circle cx="50" cy="52" r="10" /><circle cx="70" cy="56" r="10" /></g><g fill="#f5a300"><circle cx="28" cy="54" r="2.5" /><circle cx="48" cy="50" r="2.5" /><circle cx="68" cy="54" r="2.5" /></g><g fill="#6fa757"><circle cx="33" cy="57" r="2.5" /><circle cx="53" cy="53" r="2.5" /><circle cx="73" cy="57" r="2.5" /></g><g fill="#e2603a"><circle cx="29" cy="60" r="2.2" /><circle cx="49" cy="56" r="2.2" /><circle cx="69" cy="60" r="2.2" /></g></Dish>,
  RAMYEON: <Bowl soup="#e2703a"><g fill="none" stroke="#f9e08e" strokeWidth="3.5" strokeLinecap="round"><path d="M20 46q10-9 20 0t20 0 20 0M30 53q9-6 18 0t18 0" /></g><ellipse cx="62" cy="41" rx="9" ry="5" fill="#fff" /><circle cx="62" cy="41" r="3" fill="#f5a300" /></Bowl>,
  JAJANGMYEON: <Bowl soup="#4a2b1c"><g fill="none" stroke="#7d5236" strokeWidth="4" strokeLinecap="round"><path d="M22 46q14-9 28 0t28 0M30 52q12-7 22 0t20-1" /></g><g fill="#7db05a"><rect x="42" y="38" width="16" height="3" rx="1.5" transform="rotate(12 50 40)" /><rect x="46" y="42" width="16" height="3" rx="1.5" transform="rotate(-10 54 43)" /></g></Bowl>,
  JJAMPPONG: <Bowl soup="#d2401c"><g fill="none" stroke="#f8dfa8" strokeWidth="3.5" strokeLinecap="round"><path d="M22 48q14-9 28 0t28 0" /></g><path d="M34 42q4-8 12-4-2 7-12 4Z" fill="#3c4654" /><path d="M58 41q6-7 13-1-6 6-13 1Z" fill="#f58b62" /><circle cx="50" cy="52" r="3" fill="#6fa757" /></Bowl>,
  MALATANG: <Bowl soup="#c23a1c"><g fill="none" stroke="#f6deb0" strokeWidth="3" strokeLinecap="round"><path d="M24 46q12-10 24 0M52 50q12-10 24-2" /></g><circle cx="42" cy="40" r="5" fill="#fff" /><path d="M58 38h14l-3 7H60Z" fill="#6fa757" /></Bowl>,
  SUSHI: <Dish><g><rect x="17" y="52" width="28" height="13" rx="6" fill="#fff" stroke="#d5d9df" /><path d="M15 53q15-14 32 0v4H15Z" fill="#f58b62" /><rect x="54" y="52" width="28" height="13" rx="6" fill="#fff" stroke="#d5d9df" /><path d="M52 53q15-14 32 0v4H52Z" fill="#e2445c" /></g></Dish>,
  DONKATSU: <Dish><ellipse cx="52" cy="54" rx="26" ry="13" fill="#c98138" /><path d="M36 47l-3 13M46 43l-3 22M57 42l-3 24M68 45l-3 18" stroke="#8f5519" strokeWidth="2.5" /><circle cx="24" cy="60" r="8" fill="#a9d38b" /></Dish>,
  UDON: <Bowl soup="#efe0b6"><g fill="none" stroke="#fff" strokeWidth="5.5" strokeLinecap="round"><path d="M22 47q14-9 28 0t28 0" /></g><circle cx="38" cy="41" r="6" fill="#fff" stroke="#f0a7b6" strokeWidth="2" /><path d="M56 37h15v9H56Z" fill="#e0a54a" /></Bowl>,
  CURRY: <Dish><path d="M22 58a28 13 0 0 1 28-14v27a28 13 0 0 1-28-13Z" fill="#fff" stroke="#e3e5e8" /><path d="M50 44a28 13.500 0 0 1 0 27q-6-13 0-27Z" fill="#c8831f" /><g fill="#e98a3a"><rect x="58" y="52" width="6" height="5" rx="1" /><rect x="66" y="58" width="6" height="5" rx="1" /></g></Dish>,
  PASTA: <Dish><g fill="none" stroke="#efc15a" strokeWidth="4" strokeLinecap="round"><path d="M28 60q22-24 44-4M30 54q20 22 42 6M34 64q16-26 34-14" /></g><circle cx="44" cy="52" r="5" fill="#d9391e" /><circle cx="59" cy="58" r="5" fill="#d9391e" /><path d="M50 48q6-8 10 0Z" fill="#4d8f5e" /></Dish>,
  BURGER: <><path d="M16 48q0-26 34-26t34 26Z" fill="#dc9a48" /><g fill="#fbe7c3"><circle cx="38" cy="34" r="1.8" /><circle cx="50" cy="29" r="1.8" /><circle cx="62" cy="35" r="1.8" /></g><path d="M12 50q6 8 13 0t13 0 13 0 13 0 13 0 11 0v5H12Z" fill="#7db05a" /><rect x="14" y="56" width="72" height="11" rx="5" fill="#7a4326" /><path d="M16 66h68l-14 7Z" fill="#f2b632" /><path d="M16 71h68v6a9 9 0 0 1-9 9H25a9 9 0 0 1-9-9Z" fill="#dc9a48" /></>,
  PHO: <Bowl soup="#f6ead2"><g fill="none" stroke="#fff" strokeWidth="4" strokeLinecap="round"><path d="M22 47q14-10 28 0t28 0" /></g><ellipse cx="38" cy="42" rx="9" ry="4" fill="#a8785a" /><g fill="#6fa757"><circle cx="60" cy="42" r="3.5" /><circle cx="66" cy="46" r="3" /></g></Bowl>,
  SANDWICH: <><path d="M14 66 50 24 86 66Z" fill="#f0cf96" stroke="#b98645" strokeWidth="3" strokeLinejoin="round" /><path d="M12 68h76v6H12Z" fill="#7db05a" /><path d="M14 74h72v5H14Z" fill="#e2603a" /><path d="M14 79h72v5a4 4 0 0 1-4 4H18a4 4 0 0 1-4-4Z" fill="#f0cf96" stroke="#b98645" strokeWidth="2" /></>,
};
// 뚜껑의 색은 종류마다 다르다
export const LID_COLORS = ["#c3002f", "#e2703a", "#8a5a2b", "#135fcd", "#00745f", "#6d50cb", "#5b6572"];

/** 음식 하나의 그림. 올린 그림, 그려 둔 그림, 뚜껑 덮은 접시의 차례로 보인다. 이름은 옆에 글로 있어 읽지 않는다 */
export function FoodArt({ food: { art, imageUrl, tone } }: { food: Pick<ReelFood, "art" | "imageUrl" | "tone"> }) {
  // eslint-disable-next-line @next/next/no-img-element
  if (imageUrl) return <img className={s.food} src={imageUrl} alt="" />;
  const lid = LID_COLORS[tone % LID_COLORS.length];
  return (
    <svg className={s.food} viewBox="0 0 100 100" aria-hidden="true">
      {(art && ARTS[art]) || (
        <>
          <ellipse cx="50" cy="76" rx="45" ry="11" fill="#fff" stroke="#d5d9df" strokeWidth="2" />
          <path d="M14 73a36 38 0 0 1 72 0Z" fill={lid} /><path d="M24 66a27 28 0 0 1 17-22" fill="none" stroke="#fff" strokeWidth="4" strokeLinecap="round" opacity=".55" />
          <rect x="11" y="71" width="78" height="6" rx="3" fill={lid} /><rect x="11" y="71" width="78" height="6" rx="3" opacity=".16" />
          <circle cx="50" cy="30" r="6" fill={lid} /><circle cx="50" cy="30" r="6" opacity=".16" />
        </>
      )}
    </svg>
  );
}
