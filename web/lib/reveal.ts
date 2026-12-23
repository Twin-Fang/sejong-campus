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

// 옮겨 갈 화면이 그려질 때까지 기다렸다가 원을 펼친다. 2초가 지나면 그냥 펼친다. 답 화면은 제목이 없어 입력칸을 본다
export const drawn = (path: string) => new Promise<void>((done) => {
  const until = performance.now() + 2000;
  const check = () => ((location.pathname === path && document.querySelector("main h1, main textarea")) || performance.now() > until ? done() : void setTimeout(check, 50));
  check();
});
