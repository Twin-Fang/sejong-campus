// 받은 크레딧 동전이 누른 자리에서 머리줄의 잔액으로 날아간다. 움직임을 줄인 기기에서는 건너뛴다
const COINS = 6;
const SIZE = 22;

export async function flyCoins(from: DOMRect): Promise<void> {
  const wallet = document.querySelector("[data-wallet]");
  const icon = wallet?.querySelector("svg");
  if (!wallet || !icon || matchMedia("(prefers-reduced-motion: reduce)").matches) return;
  const to = wallet.getBoundingClientRect();
  const x = from.x + from.width / 2 - SIZE / 2, y = from.y + from.height / 2 - SIZE / 2;
  const dx = to.x + 8 - x, dy = to.y + 6 - y;
  await Promise.all(Array.from({ length: COINS }, (_, i) => {
    const coin = icon.cloneNode(true) as SVGElement;
    coin.style.cssText = `position:fixed;z-index:30;pointer-events:none;left:${x}px;top:${y}px;width:${SIZE}px;height:${SIZE}px`;
    document.body.append(coin);
    const fly = coin.animate(
      [{ transform: "scale(.4)" }, { transform: `translate(${(i - 3) * 22}px, -56px) scale(1.15)`, offset: 0.35 }, { transform: `translate(${dx}px, ${dy}px) scale(.7)` }],
      { duration: 700, delay: i * 55, easing: "cubic-bezier(.4,0,.2,1)", fill: "backwards" });
    return fly.finished.catch(() => {}).then(() => coin.remove());
  }));
}
