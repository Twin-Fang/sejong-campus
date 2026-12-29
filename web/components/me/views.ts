import type { MenuGroup } from "./MeMenu";

/** 내 정보에서 주소의 #으로 여는 화면 */
export const VIEWS = {
  time: { title: "시간표", about: "이번 학기에 듣는 수업을 요일과 시간별로 보여 드려요." },
  grades: { title: "성적과 졸업 요건", about: "졸업까지 무엇이 남았고 무엇부터 하면 되는지 알려 드려요." },
  finance: { title: "장학금과 등록금", about: "학기마다 받은 장학금과 낸 등록금을 한곳에 모아 보여 드려요." },
  competency: { title: "역량 점수", about: "두드림에서 모은 점수가 다른 회원들 가운데 어디쯤인지 보여 드려요." },
  credit: { title: "크레딧", about: "남은 크레딧과 받고 쓴 내역을 볼 수 있어요." },
  profile: { title: "프로필", about: "나를 소개하고 다른 학생에게 알려 보세요. 넣고 싶은 것만 넣어도 돼요." },
  community: { title: "커뮤니티 활동", about: "내가 쓴 글과 댓글을 다시 보고, 차단한 학생을 풀 수 있어요." },
  ai: { title: "AI 연결", about: "쓰던 AI에게 말하면 세종캠퍼스에 바로 넣어 줘요." },
  account: { title: "계정", about: "관심 분야와 로그인 상태를 확인하고 로그아웃할 수 있어요." },
} as const;
export type View = keyof typeof VIEWS;

export const INQUIRIES = "/me/inquiries", NEW_INQUIRY = `${INQUIRIES}/new`;

/** 내 정보의 메뉴. 내 정보가 아닌 화면에서는 base에 그 주소를 준다 */
export function meGroups(base = ""): MenuGroup[] {
  const item = (key: View) => ({ key, href: `${base}#${key}`, title: VIEWS[key].title });
  return [
    { name: "공지", items: [{ key: "eligible", href: base || "#", title: "지원할 공지" }, { key: "saved", href: "/saved", title: "저장한 공지" }] },
    { name: "학교생활", items: [item("time"), item("grades"), item("finance"), item("competency")] },
    { name: "나", items: [item("credit"), item("profile"), { key: "friends", href: "/friends", title: "친구" }, item("community"), item("ai"), item("account")] },
    { name: "도움", items: [{ key: "ask", href: NEW_INQUIRY, title: "문의하기" }, { key: "inquiries", href: INQUIRIES, title: "내 문의" }] },
  ];
}
