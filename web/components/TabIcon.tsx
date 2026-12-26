import { useId, type ReactNode } from "react";
import { Icon, type IconName } from "./Icon";

const HOUSE = <path d="M9 21v-5a3 3 0 0 1 6 0v5h4a2 2 0 0 0 2-2v-9a2 2 0 0 0-.7-1.5l-7-6a2 2 0 0 0-2.6 0l-7 6A2 2 0 0 0 3 10v9a2 2 0 0 0 2 2z" />;
const GRID = <rect x="4" y="4" width="16" height="16" rx="2" />;
const GRID_LINES = <path d="M4.5 9.5h15M10 10v9.5" />;
const BUBBLE = "M14 9a2 2 0 0 1-2 2H6l-4 4V4a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2z";
const BODY = "M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2";
const HEAD = <circle cx="12" cy="7" r="4" />;
const FRAME = <rect x="3.5" y="4.5" width="17" height="15" rx="2" />;
const HILL = <path d="M4.5 16.5l4.5-4.5 3.5 3.5 2.5-2.5 4.5 4.5M15.5 8.5v.1" />;
const PAGE = <path d="M6 3h8.5L20 8.5V19a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z" />;
const PAGE_LINES = <path d="M14 3.5V9h5.5M8 13h8M8 17h5" />;
const TALK = <path d="M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1Z" />;
const DOTS = <path d="M8.5 11v.1M12 11v.1M15.5 11v.1" />;
const FLAG = "M6 5h12l-2.5 4L18 13H6";
const BAG = <path d="M6 8.5h12l1 11.5H5Z" />;

// 하단 메뉴의 그림. 고르면 fill을 채우고 cut을 뚫어 뒤가 비치게 하며, over는 그 위에 그린다.
// 앱의 app/assets/icons/*.svg, *_on.svg와 같은 모양이다
const SHAPES: Partial<Record<IconName, { line: ReactNode; fill: ReactNode; cut?: ReactNode; over?: ReactNode }>> = {
  home: { line: HOUSE, fill: HOUSE },
  calendar: { line: <>{GRID}{GRID_LINES}</>, fill: GRID, cut: GRID_LINES },
  community: {
    line: <><path d="M18 9h2a2 2 0 0 1 2 2v11l-4-4h-6a2 2 0 0 1-2-2v-1" /><path d={BUBBLE} /></>,
    fill: <path d="M12 9h8a2 2 0 0 1 2 2v11l-4-4h-6a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2z" />,
    cut: <path d={BUBBLE} strokeWidth="6" />,
    over: <path d={BUBBLE} />,
  },
  person: { line: <><path d={BODY} />{HEAD}</>, fill: <><path d={`${BODY}z`} />{HEAD}</> },
  photo: { line: <>{FRAME}{HILL}</>, fill: FRAME, cut: HILL },
  board: { line: <>{PAGE}{PAGE_LINES}</>, fill: PAGE, cut: PAGE_LINES },
  chat: { line: <>{TALK}{DOTS}</>, fill: TALK, cut: DOTS },
  flag: { line: <><path d={`M6 20V5${FLAG}`} /></>, fill: <path d={`${FLAG}z`} />, over: <path d="M6 20V5" /> },
  bag: {
    line: <>{BAG}<path d="M9 11V7.5a3 3 0 0 1 6 0V11" /></>,
    fill: BAG,
    cut: <path d="M9 11v-2.5M15 11v-2.5" />,
    over: <path fill="none" d="M9 8.5v-1a3 3 0 0 1 6 0v1" />,
  },
};

export function TabIcon({ name, on }: { name: IconName; on: boolean }) {
  // useId의 기호는 url(#…)에서 깨질 수 있어 뺀다
  const id = useId().replace(/\W/g, "");
  const shape = SHAPES[name];
  if (!shape) return <Icon name={name} />;
  return (
    <svg className="ic" viewBox="0 0 24 24" width="24" height="24" aria-hidden="true">
      {on ? (
        <>
          {shape.cut ? (
            <mask id={id} maskUnits="userSpaceOnUse" x="0" y="0" width="24" height="24">
              <rect width="24" height="24" fill="#fff" stroke="none" />
              <g stroke="#000">{shape.cut}</g>
            </mask>
          ) : null}
          <g fill="currentColor" mask={shape.cut ? `url(#${id})` : undefined}>{shape.fill}</g>
          {shape.over ? <g fill="currentColor">{shape.over}</g> : null}
        </>
      ) : shape.line}
    </svg>
  );
}
