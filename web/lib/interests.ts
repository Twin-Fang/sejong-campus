// 분류 12개: 서버의 코드, 화면 이름, 아이콘 선. 이 순서가 화면에 나오는 순서다.
// 장학금 학사모, 공모전 트로피, 해외연수 비행기, 현장실습 서류 가방, 교육·자격증 메달은 시안 flow-home-notice-v8의 그림이다.
export const INTERESTS = [
  { code: "ACADEMIC", label: "학사", icon: "M12 7c-2-1.6-4.6-2-7-1.6v12c2.4-.4 5 0 7 1.6 2-1.6 4.6-2 7-1.6v-12c-2.4-.4-5 0-7 1.6zM12 7v12" },
  { code: "SCHOLARSHIP", label: "장학금", icon: "M2.5 9.5 12 5l9.5 4.5L12 14zM6.5 11.5v4.3c1.5 1.4 3.4 2.2 5.5 2.2s4-.8 5.5-2.2v-4.3M21.5 9.5v5" },
  { code: "CONTEST", label: "공모전·해커톤", icon: "M8 4h8v5.5a4 4 0 0 1-8 0zM8 6H5v1a3 3 0 0 0 3 3M16 6h3v1a3 3 0 0 1-3 3M12 13.5V17M10 17h4v3h-4zM8 20h8" },
  { code: "EXTRACURRICULAR", label: "비교과 프로그램", icon: "M12 4l2.4 5 5.4.7-4 3.8 1 5.4L12 16.3 7.2 18.9l1-5.4-4-3.8 5.4-.7z" },
  { code: "EXCHANGE", label: "해외연수·교환학생", icon: "M17.8 19.2 16 11l3.5-3.5C21 6 21.5 4 21 3c-1-.5-3 0-4.5 1.5L13 8 4.8 6.2c-.5-.1-.9.1-1.1.5l-.3.5c-.2.5-.1 1 .3 1.3L9 12l-2 3H4l-1 1 3 2 2 3 1-1v-3l3-2 3.5 5.3c.3.4.8.5 1.3.3l.5-.2c.4-.3.6-.7.5-1.2z" },
  { code: "INTERNSHIP", label: "현장실습·인턴십", icon: "M5.5 8h13a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2h-13a2 2 0 0 1-2-2v-7a2 2 0 0 1 2-2zM9 8V6a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2M3.5 13h17" },
  { code: "RESEARCH", label: "교내 연구", icon: "M10 4h4M10.5 4v5.5L5.5 18a1.4 1.4 0 0 0 1.2 2h10.6a1.4 1.4 0 0 0 1.2-2l-5-8.5V4M8 15h8" },
  { code: "CLUB", label: "동아리·스터디", icon: "M9 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM3.5 19a5.5 5.5 0 0 1 11 0M16 5.3a3 3 0 0 1 0 5.4M17.5 14.2a5.5 5.5 0 0 1 3 4.8" },
  { code: "STARTUP", label: "창업 지원", icon: "M9.4 17h5.2M10 20h4M8.5 14a6 6 0 1 1 7 0c-.6.5-.9 1.2-.9 2v1H9.4v-1c0-.8-.3-1.5-.9-2z" },
  { code: "EDUCATION", label: "교육·자격증", icon: "M12 4a5.5 5.5 0 1 0 0 11 5.5 5.5 0 0 0 0-11zM9 14.2l-1.5 6.3 4.5-2.5 4.5 2.5-1.5-6.3M9.8 9.6l1.5 1.5 2.9-3" },
  { code: "ACTIVITY", label: "대외활동·봉사", icon: "M9 3l3 5 3-5M7 8h10a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V9a1 1 0 0 1 1-1zM12 11a1.7 1.7 0 1 0 0 3.4 1.7 1.7 0 0 0 0-3.4zM9.5 17.5h5" },
  { code: "GENERAL", label: "일반", icon: "M4 10v4h3l7 4V6l-7 4zM17.5 9.5a3.5 3.5 0 0 1 0 5" },
] as const;

export type InterestCode = (typeof INTERESTS)[number]["code"];
const BY_CODE = new Map<string, (typeof INTERESTS)[number]>(INTERESTS.map((i) => [i.code, i]));
/** 모르는 코드는 코드 그대로 보인다. */
export const interestLabel = (code: string) => BY_CODE.get(code)?.label ?? code;
export const interestIcon = (code: string) => BY_CODE.get(code)?.icon;
