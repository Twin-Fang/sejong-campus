// 포털 항목의 키를 동의 화면에 적을 한글 이름으로 바꾼다.
const NAMES: Record<string, string> = {
  studentId: "학번", name: "이름", major: "학과", grade: "학년", enrollmentStatus: "재학 상태",
  email: "이메일", phoneNumber: "전화번호", classicReading: "고전독서 인증 현황", departmentCode: "학과 코드", competency: "두드림 역량 점수", academic: "성적과 시간표, 졸업 요건", questionHistory: "질문과 답변 기록",
};
/** 표에 없는 키는 빼지 않고 키 그대로 적는다(저장하는 것을 숨기지 않는다). */
export const profileItemLabel = (key: string) => NAMES[key] ?? key;
