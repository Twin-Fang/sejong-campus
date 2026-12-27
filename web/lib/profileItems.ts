import type { IconName } from "@/components/Icon";

// 동의 화면에 적을 항목 이름. 키는 서버의 PortalProfile.CONSENT_ITEMS와 같다.
const NAMES: Record<string, string> = {
  password: "비밀번호(암호화해서 보관)",
  studentId: "학번", name: "이름", major: "학과", grade: "학년", enrollmentStatus: "재학 상태",
  competency: "역량 점수", academic: "성적, 시간표, 졸업 요건", questionHistory: "질문과 답변",
};
const USES: { icon: IconName; title: string; from: string; keys: string[]; note?: string }[] = [
  { icon: "bell", title: "나에게 맞는 소식을 골라요", from: "학교 포털의", keys: ["studentId", "name", "major", "grade", "enrollmentStatus"] },
  { icon: "door", title: "학교와 연결이 끊기면 다시 이어요", from: "학교 포털의", keys: ["password"] },
  { icon: "calendar", title: "내 성적과 졸업 요건을 보여 줘요", from: "학사정보시스템의", keys: ["academic"] },
  { icon: "bars", title: "내 역량 점수를 비교해요", from: "두드림의", keys: ["competency"] },
  { icon: "chat", title: "지난 질문을 다시 보여 줘요", from: "앞으로 남길", keys: ["questionHistory"] },
];

// 외부 AI로 보내는 것. 워커(ai.py)가 Claude에 보내는 학생 정보가 바뀌면 이 글도 고친다
export const AI_USE = {
  title: "답변과 추천을 만들 때 AI에 보내요",
  detail: "질문, 학과, 하고 싶은 일, 남은 졸업 요건을 Anthropic에 보내요. 보통 30일 안에 지워지고, 이용 정책을 어긴 글은 더 오래 남을 수 있어요.",
};

/** 서버가 보낸 항목을 쓰는 곳끼리 묶는다. 표에 없는 키도 빼지 않고 키 그대로 적는다(저장하는 것을 숨기지 않는다). */
export function consentUses(items: string[]): { icon: IconName; title: string; detail: string }[] {
  const names = (keys: string[]) => keys.map((key) => NAMES[key] ?? key).join(", ");
  const rest = items.filter((key) => !USES.some((use) => use.keys.includes(key)));
  return [
    ...USES.map((use) => ({ ...use, keys: use.keys.filter((key) => items.includes(key)) }))
      .filter((use) => use.keys.length)
      .map(({ icon, title, from, keys, note = "" }) => ({ icon, title, detail: `${from} ${names(keys)}${note}` })),
    ...(rest.length ? [{ icon: "list" as const, title: "이 정보도 저장해요", detail: names(rest) }] : []),
  ];
}
