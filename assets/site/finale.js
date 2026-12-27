// 브레인이 접힌 자리에서 SEJONG 글자가 터져 나와 모이고, 어둠이 밝아지며 시작 문구가 올라온다
(() => {
  if (!document.documentElement.classList.contains('mo')) return;
  const end = document.querySelector('.end'), stage = end.querySelector('.finale');
  const letters = [...stage.querySelectorAll('.letters img')], words = [...stage.querySelector('.after').children];
  // 글자마다 흩어지는 자리: 화면 폭·높이에 대한 비율, 크기, 회전
  const far = [[-.3, -.26, 2.6, -38], [.1, -.34, 1.7, 24], [-.08, .3, 3.1, -16], [.34, .2, 2.2, 33], [-.36, .24, 1.6, 19], [.3, -.22, 2.9, -27]];
  const unit = v => Math.min(1, Math.max(0, v)), mix = (a, b, t) => a + (b - a) * t;
  const out = t => 1 - (1 - t) ** 3;
  const inOut = t => t < .5 ? 4 * t * t * t : 1 - (-2 * t + 2) ** 3 / 2;
  const tone = (a, b, t) => `rgb(${a.map((v, i) => Math.round(mix(v, b[i], t)))})`;
  let home = [];
  const draw = () => {
    const r = end.getBoundingClientRect(), top = document.querySelector('.top').offsetHeight;
    const p = unit((top - r.top) / (r.height - stage.offsetHeight));
    const w = stage.clientWidth, h = stage.clientHeight;
    letters.forEach((img, i) => {
      const [fx, fy, size, turn] = far[i];
      const b = out(unit((p - i * .012) / .26));
      const g = inOut(unit((p - .28 - i * .022) / .28));
      const hop = Math.sin(Math.PI * unit((p - .66 - i * .025) / .12)) * -h * .05;
      const x = mix(mix(w / 2, w / 2 + fx * w, b), home[i].x, g) - home[i].x;
      const y = mix(mix(h / 2, h / 2 + fy * h, b), home[i].y, g) - home[i].y + hop;
      img.style.transform = `translate(${x}px,${y}px) scale(${mix(mix(.04, size, b), 1, g)}) rotate(${turn * b * (1 - g)}deg)`;
      img.style.opacity = unit(b * 4);
    });
    // 내일이 오는 것처럼 밤에서 아침으로
    const dawn = unit((p - .56) / .2);
    end.style.background = p ? tone([26, 28, 32], [253, 240, 242], dawn) : 'transparent';
    const flare = Math.sin(Math.PI * unit(p / .34));
    stage.style.background = flare > .01 ? `radial-gradient(circle at 50% 50%,rgb(195 0 47/${.65 * flare}),transparent ${20 + p * 130}%)` : '';
    words.forEach((el, k) => {
      const a = out(unit((p - .72 - k * .05) / .14));
      el.style.opacity = a;
      el.style.transform = `translateY(${(1 - a) * 36}px)`;
      el.style.visibility = a ? '' : 'hidden';
    });
  };
  const measure = () => {
    home = letters.map(i => ({ x: i.offsetLeft + i.offsetWidth / 2, y: i.offsetTop + i.offsetHeight / 2 }));
    draw();
  };
  new ResizeObserver(measure).observe(stage);
  addEventListener('scroll', draw, { passive: true });
})();
