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

// 본체 하단 메뉴의 면 그림. 고르면 크림슨, 아니면 글자색이다. 앱의 app/assets/icons/tab_*.svg와 같다
const SOLID = {
  home: <><rect x="32" y="6" width="6.5" height="14" rx="2"/><path fillRule="evenodd" d="M20.9 5.3A4.8 4.8 0 0 1 27.1 5.3L42.6 18.4C45 20.5 43.6 24.5 40.4 24.5H7.6C4.4 24.5 3 20.5 5.4 18.4ZM20.6 16A3.4 3.4 0 1 1 27.4 16A3.4 3.4 0 1 1 20.6 16Z"/><path fillRule="evenodd" d="M8.5 27H39.5V39.5A4.5 4.5 0 0 1 35 44H30V36.5A6 6 0 0 0 18 36.5V44H13A4.5 4.5 0 0 1 8.5 39.5Z"/></>,
  study: <><path fillRule="evenodd" d="M4 12.5Q4 10.8 5.6 10.3C12 8.4 18.5 9.2 22.5 12.5V41C18 38.2 12 37.6 6.2 38.9Q4 39.3 4 37.2ZM9.74 16.02L17.24 17.22A1.5 1.5 0 0 1 16.76 20.18L9.26 18.98A1.5 1.5 0 0 1 9.74 16.02ZM9.74 22.52L17.24 23.72A1.5 1.5 0 0 1 16.76 26.68L9.26 25.48A1.5 1.5 0 0 1 9.74 22.52ZM9.73 29.02L14.23 29.72A1.5 1.5 0 0 1 13.77 32.68L9.27 31.98A1.5 1.5 0 0 1 9.73 29.02Z"/><path d="M25.5 12.5C29.5 9.2 36 8.4 42.4 10.3Q44 10.8 44 12.5V37.2Q44 39.3 41.8 38.9C36 37.6 30 38.2 25.5 41Z"/></>,
  community: <><path d="M10 15A8 8 0 1 1 26 15A8 8 0 1 1 10 15Z"/><path d="M4 40C4 32 10 27 18 27S32 32 32 40Q32 43 29 43H7Q4 43 4 40Z"/><path d="M28.5 17A6 6 0 1 1 40.5 17A6 6 0 1 1 28.5 17Z"/><path d="M33 27C40 27 44 31.5 44 38Q44 41 41 41H35.5C35.5 35.5 33.5 31 29.5 28.2Q31 27 33 27Z"/></>,
  person: <><path d="M12.52 4.6Q12 4 12.8 4L18.2 4Q19 4 19.57 4.57L23.43 8.43Q24 9 24.57 8.43L28.43 4.57Q29 4 29.8 4L35.2 4Q36 4 35.48 4.6L30.02 10.9Q29.5 11.5 28.7 11.5L19.3 11.5Q18.5 11.5 17.98 10.9Z"/><path fillRule="evenodd" d="M13.5 14H34.5A6 6 0 0 1 40.5 20V38A6 6 0 0 1 34.5 44H13.5A6 6 0 0 1 7.5 38V20A6 6 0 0 1 13.5 14ZM20.5 16.8L27.5 16.8A1.4 1.4 0 0 1 27.5 19.6L20.5 19.6A1.4 1.4 0 0 1 20.5 16.8ZM19.6 27A4.4 4.4 0 1 1 28.4 27A4.4 4.4 0 1 1 19.6 27ZM15 38C15 34.4 18.5 33 24 33S33 34.4 33 38Q33 39.6 31.4 39.6H16.6Q15 39.6 15 38Z"/></>,
};
export type SolidName = keyof typeof SOLID;

export function TabIcon({ name, on, solid }: { name: IconName; on: boolean; solid?: SolidName }) {
  // useId의 기호는 url(#…)에서 깨질 수 있어 뺀다
  const id = useId().replace(/\W/g, "");
  const shape = SHAPES[name];
  if (solid) return <svg className="ic" viewBox="0 0 48 48" width="24" height="24" aria-hidden="true"><g fill="currentColor" stroke="none">{SOLID[solid]}</g></svg>;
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
