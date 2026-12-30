import type { IconName } from "@/components/Icon";

/** 가입 첫 화면에 먼저 보이는 좋은 점 */
export const BENEFITS: { icon: IconName; title: string; about: string }[] = [
  { icon: "bell", title: "나에게 맞는 소식을 골라 드려요", about: "학과와 학년에 맞는 공지를 먼저 보여 드려요." },
  { icon: "calendar", title: "졸업까지 남은 것을 알려 드려요", about: "시간표와 졸업 요건을 한곳에서 봐요." },
  { icon: "chat", title: "궁금한 것을 바로 물어봐요", about: "학교 생활에 대한 질문에 AI가 답해요." },
];

// 동의 내용에 적을 항목 이름. 키는 서버의 PortalProfile.CONSENT_ITEMS와 같다.
const NAMES: Record<string, string> = {
  password: "학교 포털 비밀번호(암호화)",
  studentId: "학번", name: "이름", major: "학과", grade: "학년", enrollmentStatus: "재학 상태",
  competency: "두드림 역량 점수", academic: "성적, 시간표, 졸업 요건", questionHistory: "질문과 답변",
};
const USES: { title: string; keys: string[] }[] = [
  { title: "맞춤 소식", keys: ["studentId", "name", "major", "grade", "enrollmentStatus"] },
  { title: "학교와 연결 유지", keys: ["password"] },
  { title: "학업 정보 보기", keys: ["academic"] },
  { title: "역량 비교", keys: ["competency"] },
  { title: "지난 질문 다시 보기", keys: ["questionHistory"] },
];

// 외부 AI로 보내는 것은 워커(ai.py)가 Claude에 보내는 학생 정보가 바뀌면 함께 고친다
export const CONSENT_NOTES = [
  { title: "보관 기간", about: "탈퇴하면 바로 지워요. 비밀번호는 학교가 받아 주지 않을 때도 바로 지워요." },
  { title: "외국으로 보내는 정보", about: "답변과 추천을 만들 때 질문, 학과, 하고 싶은 일, 남은 졸업 요건을 Anthropic(미국)에 보내요. 보통 30일 안에 지워지고, 이용 정책을 어긴 글은 더 오래 남을 수 있어요." },
  { title: "동의하지 않으면", about: "동의하지 않을 수 있어요. 대신 가입할 수 없어요." },
];

/** 서버가 보낸 항목을 쓰는 곳끼리 묶는다. 표에 없는 키도 빼지 않고 키 그대로 적는다(저장하는 것을 숨기지 않는다). */
export function consentUses(items: string[]): { title: string; detail: string }[] {
  const rest = items.filter((key) => !USES.some((use) => use.keys.includes(key)));
  return [...USES, { title: "그 밖의 정보", keys: rest }]
    .map(({ title, keys }) => ({ title, detail: keys.filter((key) => items.includes(key)).map((key) => NAMES[key] ?? key).join(", ") }))
    .filter((use) => use.detail);
}
