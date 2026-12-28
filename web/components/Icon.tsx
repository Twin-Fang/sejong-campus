import type { ReactNode } from "react";

// 둥글고 굵은 선 아이콘. data-a는 올리거나 눌렀을 때의 움직임이다(globals.css).
const ICONS = {
  home: <g data-a="hop"><path d="M4.5 11 12 4.5l7.5 6.5V19a1 1 0 0 1-1 1h-13a1 1 0 0 1-1-1ZM10 20v-5.5h4V20" /></g>,
  search: <g data-a="wiggle"><circle cx="10.5" cy="10.5" r="6.5" /><path d="M15.5 15.5 20 20" /></g>,
  map: <g data-a="wiggle"><path d="M4 6.5 9 4.5l6 2 5-2v13l-5 2-6-2-5 2Z" /><path d="M9 4.5v13M15 6.5v13" /></g>,
  knowledge: <g data-a="pop"><path d="M12 12 6 6M12 12l7-5M12 12l-6 7M12 12l6 6" /><circle cx="12" cy="12" r="2.6" /></g>,
  bookmark: <g data-a="hop"><path d="M7.5 4h9A1.5 1.5 0 0 1 18 5.5V20l-6-4-6 4V5.5A1.5 1.5 0 0 1 7.5 4Z" /></g>,
  person: <g data-a="pop"><circle cx="12" cy="8.5" r="3.5" /><path d="M5 20a7 7 0 0 1 14 0" /></g>,
  arrow: <g data-a="nudge"><path d="M5 12h14" /><path d="m13 6 6 6-6 6" /></g>,
  down: <path d="m6 9 6 6 6-6" />,
  // 전체 메뉴와 홈 바로가기
  meal: <g data-a="wiggle"><path d="M7 4v16M4 4v4a3 3 0 0 0 6 0V4M17 20v-6M17 14V4c-2 1-3 3.2-3 6v4Z" /></g>,
  seat: <path d="M7 4v9h10V4M7 13l-1.5 7M17 13l1.5 7M7 8.5h10" />,
  door: <g data-a="hop"><path d="M6.5 20V5a1 1 0 0 1 1-1h9a1 1 0 0 1 1 1v15M4 20h16M14 12v.1" /></g>,
  book: <g data-a="hop"><path d="M12 7C10 5.4 7.3 5 4 5v13c3.3 0 6 .4 8 2 2-1.6 4.7-2 8-2V5c-3.3 0-6 .4-8 2ZM12 7v13" /></g>,
  star: <g data-a="pop"><path d="m12 4 2.5 5 5.5.8-4 3.9 1 5.5-5-2.6-5 2.6 1-5.5-4-3.9 5.5-.8Z" /></g>,
  paper: <g data-a="hop"><path d="M7 4h7l4 4v11a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V5a1 1 0 0 1 1-1ZM9.5 12h5M9.5 16h5" /></g>,
  cap: <g data-a="hop"><path d="m12 5 9.5 4.5L12 14 2.5 9.5ZM6.5 11.5V17c1.5 1.3 3.3 2 5.5 2s4-.7 5.5-2v-5.5" /></g>,
  flask: <g data-a="wiggle"><path d="M9 4h6M10 4v5.5l-5 8.5a1.3 1.3 0 0 0 1.2 2h11.6a1.3 1.3 0 0 0 1.2-2l-5-8.5V4M8 15h8" /></g>,
  ticket: <g data-a="wiggle"><path d="M5 6.5h14a1 1 0 0 1 1 1v2.3a2.3 2.3 0 0 0 0 4.4v2.3a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1v-2.3a2.3 2.3 0 0 0 0-4.4V7.5a1 1 0 0 1 1-1ZM14 10v4" /></g>,
  gift: <g data-a="hop"><path d="M5 11h14v8.5H5ZM4 7.5h16V11H4ZM12 7.5v12M12 7.5C8 7.5 7.5 3.5 9.8 3.5c1.7 0 2.2 2.3 2.2 4 0-1.7.5-4 2.2-4 2.3 0 1.8 4-2.2 4" /></g>,
  // 장터: 내 거래, 중고거래, 공동구매, 심부름, 만날 곳, 모두 보기
  bag: <g data-a="hop"><path d="M6 8.5h12l1 11.5H5ZM9 11V7.5a3 3 0 0 1 6 0V11" /></g>,
  tag: <path d="M4.5 5.5h7l8 8-6.5 6.5-8.5-8.5ZM8.7 9.7v.1" />,
  box: <path d="M4.5 8 12 4l7.5 4v8L12 20l-7.5-4ZM4.5 8l7.5 4 7.5-4M12 12v8" />,
  todo: <path d="M9 5.5H6.5a1 1 0 0 0-1 1V19a1 1 0 0 0 1 1h11a1 1 0 0 0 1-1V6.5a1 1 0 0 0-1-1H15M9 4h6v3.5H9ZM9 13.5l2.2 2.2 4-4.2" />,
  // 같이 하기의 종류: 택시, 프로젝트, 공모전, 운동과 취미
  taxi: <path d="M5 16v-4.5L7 7h10l2 4.5V16ZM5 11.5h14M10 7V4.5h4V7M7 16v2.5M17 16v2.5M8 13.8v.1M16 13.8v.1" />,
  stack: <path d="m12 4 8 4-8 4-8-4ZM4 12l8 4 8-4M4 16l8 4 8-4" />,
  trophy: <path d="M8 4h8v6a4 4 0 0 1-8 0ZM8 6H4.5A3.5 3.5 0 0 0 8 10M16 6h3.5a3.5 3.5 0 0 1-3.5 4M12 14v4M8.5 20h7" />,
  ball: <path d="M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M12 4v16M4 12h16" />,
  pin: <path d="M12 20.5s-6.5-5.6-6.5-10.5a6.5 6.5 0 0 1 13 0c0 4.9-6.5 10.5-6.5 10.5ZM12 8a2 2 0 1 0 0 4a2 2 0 1 0 0-4" />,
  // 학교 주변: 카페, 술집, 또 갈래요, 길 찾기
  cup: <path d="M5 8h11v6a5 5 0 0 1-5 5h-1a5 5 0 0 1-5-5ZM16 9.5h1.5a2.5 2.5 0 0 1 0 5H16M8 5V3.5M12 5V3.5" />,
  beer: <path d="M6 8h9v11.5H6ZM15 10.5h2.5a1.5 1.5 0 0 1 1.5 1.5v3a1.5 1.5 0 0 1-1.5 1.5H15M6 8a2.5 2.5 0 0 1 1-4.5 3.5 3.5 0 0 1 6 0A2.5 2.5 0 0 1 15 8M9 11.5V16M12 11.5V16" />,
  again: <path d="M5 11a7 7 0 0 1 12-4l2 2M19 5v4h-4M19 13a7 7 0 0 1-12 4l-2-2M5 19v-4h4" />,
  way: <path d="M12 3.5 20.5 12 12 20.5 3.5 12ZM9.5 14v-2.5h5M12.5 9.5l2 2-2 2" />,
  // 장터의 사진 넣기
  camera: <path d="M8.5 7 10 4.5h4L15.5 7H19a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V8a1 1 0 0 1 1-1ZM12 9.5a3.2 3.2 0 1 0 0 6.4a3.2 3.2 0 1 0 0-6.4" />,
  // 채팅: 사진 보내기, 뒤로, 알림 끔, 단체 방
  photo: <path d="M5 5h14a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1ZM4.5 16l4.5-4.5 3.5 3.5 2.5-2.5 4.5 4.5M15.5 9v.1" />,
  left: <path d="m15 5-7 7 7 7" />,
  mute: <path d="M8 6.7A5.5 5.5 0 0 1 17.5 11v3.5M6.5 11v5.5L5 18h12M10.5 20.5h3M4.5 4.5l15 15" />,
  people: <path d="M9 5a3 3 0 1 0 0 6a3 3 0 1 0 0-6M3.5 19a5.5 5.5 0 0 1 11 0M15.5 5.4a3 3 0 0 1 0 5.2M17 14.2a5.5 5.5 0 0 1 3.5 4.8" />,
  // 말풍선에 점이 있으면 채팅, 없으면 커뮤니티다
  talk: <path d="M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1ZM8.5 11v.1M12 11v.1M15.5 11v.1" />,
  tack: <path d="M9 4.5h6M10 4.5v6L8 14h8l-2-3.5v-6M12 14v5.5" />,
  // 채팅방 위의 공지
  horn: <path d="M4.5 10v4h3l8.5 4.5v-13L7.5 10ZM8.5 14l1 5h2.5l-.8-3.6M19 9.5a3.5 3.5 0 0 1 0 5" />,
  // 집현캠퍼스: 비밀번호, 연결
  lock: <path d="M7 11h10a1 1 0 0 1 1 1v7a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1v-7a1 1 0 0 1 1-1ZM8.5 11V8a3.5 3.5 0 0 1 7 0v3" />,
  link: <path d="M10 14a4 4 0 0 0 5.7 0l3-3A4 4 0 0 0 13 5.3l-1.2 1.2M14 10a4 4 0 0 0-5.7 0l-3 3A4 4 0 0 0 11 18.7l1.2-1.2" />,
  next: <path d="m9 6 6 6-6 6" />,
  // 스토리 멈추기와 이어 보기(강의 영상에도 쓴다), 사진이 여러 장인 글
  pause: <path d="M9 6v12M15 6v12" />,
  play: <path d="M8 5.5v13l10.5-6.5Z" />,
  layers: <path d="M8 8h11v11H8zM5 16V5h11" />,
  // 관리자 메뉴와 설정 묶음
  grid: <path d="M5 4.5h5v6H5zM14 4.5h5v4h-5zM14 12.5h5v7h-5zM5 14.5h5v5H5z" />,
  alert: <path d="M12 4.5 20.5 19h-17ZM12 10.5v3.5M12 16.6v.1" />,
  flag: <path d="M6 20V5M6 5h12l-2.5 4L18 13H6" />,
  sliders: <path d="M5 8h8M17 8h2M5 16h2M11 16h8M13 6h4v4h-4zM7 14h4v4H7z" />,
  chat: <path d="M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1Z" />,
  // 고전독서
  books: <path d="M4.5 4.5h4v15h-4zM8.5 4.5h4v15h-4zM13.7 6l3.8-1 3 13.8-3.8 1z" />,
  // 동의 화면의 쓰는 곳: 소식, 성적과 시간표, 역량 점수
  bell: <path d="M6.5 16.5V11a5.5 5.5 0 0 1 11 0v5.5l1.5 1.5H5ZM10.5 20.5h3" />,
  calendar: <path d="M6 6h12a1.5 1.5 0 0 1 1.5 1.5v10A1.5 1.5 0 0 1 18 19H6a1.5 1.5 0 0 1-1.5-1.5v-10A1.5 1.5 0 0 1 6 6ZM8.5 4v4M15.5 4v4M4.5 11h15" />,
  bars: <path d="M6 19v-6M12 19V5M18 19V9" />,
  inbox: <path d="M12 4v10M8 10l4 4 4-4M5 19h14" />,
  list: <path d="M5 7h14M5 12h14M5 17h14" />,
  board: <path d="M5 6h14M5 12h14M5 18h9" />,
  // 크레딧
  coin: <g data-a="hop"><path className="coin" fillRule="evenodd" d="M12 1a11 11 0 1 0 0 22a11 11 0 1 0 0-22ZM16.17 7.83A5.9 5.9 0 1 0 16.17 16.17A1.4 1.4 0 0 0 14.19 14.19A3.1 3.1 0 1 1 14.19 9.81A1.4 1.4 0 0 0 16.17 7.83Z" /></g>,
  // 커뮤니티
  community: <g data-a="pop"><path d="M18 9h2a2 2 0 0 1 2 2v11l-4-4h-6a2 2 0 0 1-2-2v-1M14 9a2 2 0 0 1-2 2H6l-4 4V4a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2z" /></g>,
  heart: <g data-a="pop"><path d="M12 19.5S4.5 15 4.5 9.6A4 4 0 0 1 12 7.6a4 4 0 0 1 7.5 2C19.5 15 12 19.5 12 19.5Z" /></g>,
  // AI 답변 평가. 싫어요는 좋아요를 위아래로 뒤집은 그림이다
  thumbUp: <g data-a="hop"><path d="M4.5 11H8v8.5H4.5ZM8 11l3.7-6.6a2.2 2.2 0 0 1 2.4 2.7L13.4 10h4.4a2 2 0 0 1 2 2.3l-.9 5.5a2 2 0 0 1-2 1.7H8" /></g>,
  thumbDown: <g data-a="hop"><path d="M4.5 13H8V4.5H4.5ZM8 13l3.7 6.6a2.2 2.2 0 0 0 2.4-2.7L13.4 14h4.4a2 2 0 0 0 2-2.3l-.9-5.5a2 2 0 0 0-2-1.7H8" /></g>,
  clip: <path d="M18 11.5l-6.5 6.5a4 4 0 0 1-5.6-5.6l7-7a2.7 2.7 0 0 1 3.8 3.8l-6.6 6.6" />,
  pen: <path d="M5 19l1-4L16.5 4.5l3 3L9 18Z" />,
  more: <path d="M6 12v.1M12 12v.1M18 12v.1" />,
  // 채팅의 이모티콘
  smile: <g><circle cx="12" cy="12" r="8" /><path d="M9 10v.1M15 10v.1M8.5 14a4 4 0 0 0 7 0" /></g>,
  smilePlus: <path d="M13 4.1A8 8 0 1 0 19.9 11M9 10v.1M15 10v.1M8.5 14a4 4 0 0 0 7 0M18.5 3v5M16 5.5h5" />,
  copy: <path d="M8.5 8.5h10a1 1 0 0 1 1 1v9a1 1 0 0 1-1 1h-9a1 1 0 0 1-1-1ZM5.5 15.5a1 1 0 0 1-1-1v-9a1 1 0 0 1 1-1h9a1 1 0 0 1 1 1" />,
  send: <path d="M4.5 5 20 12 4.5 19l2.5-7ZM7 12h6" />,
  reply: <path d="M6 5v7a3 3 0 0 0 3 3h9M14 11l4 4-4 4" />,
  // 판정과 조건의 결과: 맞아요, 달라요, 확인 필요, 끝났어요
  check: <path d="M5 12.5l4.5 4.5L19 7.5" />,
  plus: <path d="M12 5v14M5 12h14" />,
  minus: <path d="M5 12h14" />,
  // 미니게임, 소리 켜기와 끄기
  wheel: <g data-a="wiggle"><path d="M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M12 4v16M5 8l14 8M19 8 5 16" /></g>,
  sound: <path d="M5 9.5v5h3.5l4.5 4v-13l-4.5 4ZM16.5 9a4 4 0 0 1 0 6M18.8 6.5a7.5 7.5 0 0 1 0 11" />,
  soundOff: <path d="M5 9.5v5h3.5l4.5 4v-13l-4.5 4ZM16.5 10l4 4M20.5 10l-4 4" />,
  no: <path d="M7 7l10 10M17 7L7 17" />,
  unknown: <path d="M9 9.2a3 3 0 1 1 4.3 2.7c-.8.4-1.3 1-1.3 1.9M12 17.6v.1" />,
  // 비밀번호 칸: 보이면 뜬 눈, 가려지면 감은 눈
  eye: <g><path d="M3 12c2.2-4 5.2-6 9-6s6.8 2 9 6c-2.2 4-5.2 6-9 6s-6.8-2-9-6Z" /><circle cx="12" cy="12" r="2.4" /></g>,
  eyeClosed: <path d="M3 10c2.2 3.6 5.2 5.4 9 5.4s6.8-1.8 9-5.4M12 15.4V19M6.6 14l-1.9 2.8M17.4 14l1.9 2.8" />,
  wand: <path d="M4 20 15 9M17 3v4M15 5h4M9 4v2M8 5h2" />,
  clock: <g><circle cx="12" cy="12" r="8" /><path d="M12 7.5V12l3 2" /></g>,
} satisfies Record<string, ReactNode>;

export type IconName = keyof typeof ICONS;
export const ICON_NAMES = Object.keys(ICONS) as IconName[];

export function Icon({ name, size = 24 }: { name: IconName; size?: number }) {
  return (
    <svg className="ic" viewBox="0 0 24 24" width={size} height={size} style={{ width: size, height: size }} aria-hidden="true">
      {ICONS[name]}
    </svg>
  );
}

/** 누른 뒤에도 움직임이 끝까지 보이게 한다(손가락으로 누를 때는 올린 상태가 없다). */
export function playHit(el: HTMLElement): void {
  el.classList.remove("is-go");
  void el.offsetWidth;
  el.classList.add("is-go");
  setTimeout(() => el.classList.remove("is-go"), 750);
}
