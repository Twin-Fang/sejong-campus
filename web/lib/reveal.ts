/** 누른 것을 중심으로 새 화면이 원으로 퍼지며 나타난다(globals.css의 reveal). 지원하지 않는 브라우저에서는 바로 바꾼다. */
export function revealFrom(el: Element, update: () => void | Promise<void>): void {
  const r = el.getBoundingClientRect(), x = r.left + r.width / 2, y = r.top + r.height / 2;
  const root = document.documentElement;
  // 원이 화면의 가장 먼 모서리까지 닿는 반지름
  root.style.setProperty("--mx", `${x}px`);
  root.style.setProperty("--my", `${y}px`);
  root.style.setProperty("--mr", `${Math.hypot(Math.max(x, innerWidth - x), Math.max(y, innerHeight - y))}px`);
  if (document.startViewTransition) document.startViewTransition(update);
  else void update();
}
