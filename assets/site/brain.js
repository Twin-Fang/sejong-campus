// 35가지 기능을 3D 브레인으로 잇고, 스크롤하면 기능 하나로 다가가 화면을 꺼내 보인다.
// 기능 이름과 아이콘은 위의 목록에서, 영상은 .live의 figure에서 가져온다. 움직임을 끄면 figure가 그대로 보인다.
(() => {
  if (!document.documentElement.classList.contains('mo')) return;
  const section = document.querySelector('.live');
  const el = (tag, cls, html = '') => Object.assign(document.createElement(tag), { className: cls, innerHTML: html });
  const unit = v => Math.min(1, Math.max(0, v));
  const mix = (a, b, t) => a + (b - a) * t;

  const groups = [...document.querySelectorAll('.all .group')].map(g => ({
    name: g.querySelector('h3').textContent,
    items: [...g.querySelectorAll('li')].map(li => ({
      name: li.querySelector('b').textContent,
      about: li.querySelector('span').textContent,
      icon: li.querySelector('svg').outerHTML,
    })),
  }));
  const clips = new Map([...section.querySelectorAll('figure')].map(f => [f.dataset.node, f]));
  // 화면을 꺼내 보이는 순서
  const tour = ['질문', '시간표 짜기', '수강신청 연습', '약속', '같이 하기', '장터', '피드', '미니게임', '행사', '지도', '할 일'].filter(n => clips.has(n));
  // 갈래를 넘어 이어지는 기능. "다 연결돼 있다"를 보여 주는 선이다
  const across = [['약속', '채팅'], ['장터', '채팅'], ['같이 하기', '채팅'], ['시간표 짜기', '내 과목'], ['시간표 짜기', '강의평'], ['지도', '행사'], ['지도', '교내 식당'], ['할 일', '친구'], ['질문', '저장한 공지'], ['내 브레인', '질문'], ['미니게임', '친구'], ['연구실 모집', '질문'], ['동아리', '행사'], ['내 과목', '할 일']];

  // 갈래마다 구의 한쪽에 모은다
  const centers = [[-.85, -.35, .4], [.85, -.15, .35], [.1, .8, .55], [-.45, .25, -.85], [.3, -.8, -.5]];
  const norm = ([x, y, z]) => { const l = Math.hypot(x, y, z); return [x / l, y / l, z / l]; };
  const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
  const shape = ([x, y, z]) => [x * 1.2, y * .92, z];
  const nodes = [{ name: '세종캠퍼스', kind: 'core', at: [0, 0, 0] }];
  const links = [];
  groups.forEach((group, g) => {
    const c = norm(centers[g]), u = norm(cross(c, [0, 1, .3])), v = cross(c, u), hub = nodes.length;
    nodes.push({ name: group.name, kind: 'hub', group: g, at: shape(c.map(k => k * .55)) });
    links.push([0, hub]);
    group.items.forEach((item, i) => {
      const r = .18 + .62 * Math.sqrt((i + .5) / group.items.length), a = i * 2.39996;
      const at = shape(norm(c.map((k, d) => k + r * (Math.cos(a) * u[d] + Math.sin(a) * v[d]))));
      links.push([hub, nodes.length]);
      nodes.push({ ...item, kind: 'leaf', group: g, hub, at });
    });
  });
  const find = name => nodes.findIndex(n => n.name === name && n.kind === 'leaf');
  across.forEach(([a, b]) => { const i = find(a), j = find(b); if (i > 0 && j > 0) links.push([i, j]); });

  const total = nodes.filter(n => n.kind === 'leaf').length;
  const orbit = el('div', 'orbit');
  const canvas = el('canvas', 'net'), layer = el('div', 'nodes');
  canvas.setAttribute('aria-hidden', 'true');
  layer.setAttribute('aria-hidden', 'true');
  const cap = el('div', 'cap', '<p class="tag"></p><h2></h2><p class="about"></p>');
  const [tag, title, about] = cap.children;
  nodes.forEach(n => {
    n.el = el('div', 'n ' + n.kind, n.kind === 'leaf' ? `<i>${n.icon}</i><span>${n.name}</span>` : n.kind === 'hub' ? `<span>${n.name}</span>` : '<img src="assets/site/app-gate.webp" alt=""><img class="ball" src="assets/site/app-ball.webp" alt="">');
    layer.append(n.el);
  });
  const screens = tour.map(name => ({ node: find(name), fig: clips.get(name), web: !!clips.get(name).querySelector('.browser'), k: 0 }));
  orbit.append(canvas, layer, cap, ...screens.map(s => s.fig));
  section.replaceChildren(orbit);
  section.classList.add('graph');
  // 처음과 끝에 한 칸씩을 더한다
  const steps = tour.length + 2;
  section.style.height = `calc(${steps * 62}svh + 100svh)`;

  const ctx = canvas.getContext('2d');
  let w = 0, h = 0, yaw = .6, pitch = -.15, zoom = 1, focus = 0, current = -2, raf = 0, last = 0, spin = 0;
  const resize = () => {
    const d = devicePixelRatio || 1;
    w = orbit.clientWidth; h = orbit.clientHeight;
    canvas.width = w * d; canvas.height = h * d;
    ctx.setTransform(d, 0, 0, d, 0, 0);
  };
  const stepNow = () => {
    const r = section.getBoundingClientRect(), top = document.querySelector('.top').offsetHeight;
    return Math.min(steps - 1, Math.floor(unit((top - r.top) / (r.height - orbit.offsetHeight)) * steps));
  };
  const show = step => {
    current = step;
    const s = screens[step - 1];
    screens.forEach(x => {
      const video = x.fig.querySelector('video');
      if (x === s) { video.currentTime = 0; video.play().catch(() => {}); }
      else video.pause();
    });
    const next = screens[step];
    if (next) next.fig.querySelector('video').preload = 'auto';
    cap.classList.remove('go');
    void cap.offsetWidth;
    cap.classList.add('go');
    cap.classList.toggle('mid', !s);
    if (s) {
      const n = nodes[s.node];
      tag.textContent = `${s.web ? '웹' : '앱'} · ${groups[n.group].name}`;
      title.textContent = s.fig.querySelector('figcaption').textContent;
      about.textContent = n.about;
    } else if (step <= 0) {
      tag.textContent = `${total}가지 기능`;
      title.textContent = '전부 이어져 있어요';
      about.textContent = '스크롤하면 하나씩 꺼내 보여 드려요';
    } else {
      tag.textContent = '앱과 웹';
      title.textContent = '한 계정으로 이어서 써요';
      about.textContent = `${total}가지가 하나의 캠퍼스 브레인에서 만나요`;
    }
  };

  const frame = now => {
    const dt = Math.min(.05, (now - last) / 1000 || .016);
    last = now;
    const step = stepNow();
    if (step !== current) show(step);
    const s = screens[step - 1], ease = 1 - Math.pow(.002, dt);
    spin += dt;
    // 고른 점이 앞으로 오게 돌린다. 고른 것이 없으면 천천히 돈다
    let ty = yaw + dt * .22, tp = -.18 + Math.sin(spin * .4) * .06;
    if (s) {
      const [x, y, z] = nodes[s.node].at;
      ty = -Math.atan2(x, z) + Math.sin(spin * .7) * .08;
      tp = Math.atan2(y, Math.hypot(x, z)) + (w < 761 ? .32 : .5); // 가운데 로고를 가리지 않게 조금 위에 둔다
    }
    yaw += Math.atan2(Math.sin(ty - yaw), Math.cos(ty - yaw)) * (s ? ease : 1);
    pitch += (tp - pitch) * ease;
    focus += ((s ? 1 : 0) - focus) * ease;
    zoom += ((s ? 1.18 : 1) - zoom) * ease;

    const narrow = w < 761;
    const base = narrow ? Math.min(w * .36, h * .21) : Math.min(w * .27, h * .38);
    const cx = narrow ? w * .5 : mix(w * .5, w * .31, focus);
    const cy = narrow ? mix(h * .58, h * .41, focus) : mix(h * .6, h * .55, focus);
    const cosY = Math.cos(yaw), sinY = Math.sin(yaw), cosP = Math.cos(pitch), sinP = Math.sin(pitch);
    const active = s ? nodes[s.node] : null;
    nodes.forEach((n, i) => {
      const [x, y, z] = n.at;
      const x1 = x * cosY + z * sinY, z1 = z * cosY - x * sinY;
      const y1 = y * cosP - z1 * sinP, z2 = y * sinP + z1 * cosP;
      const p = 3.2 / (3.2 - z2);
      n.x = cx + x1 * base * zoom * p; n.y = cy + y1 * base * zoom * p;
      n.z = z2; n.p = p;
      const lit = !active || n === active || i === 0 || i === active.hub;
      const depth = n.kind === 'core' ? 1 : .28 + .72 * unit((z2 + 1) / 2);
      n.el.style.transform = `translate(${n.x}px,${n.y}px) translate(-50%,-50%) scale(${p * (narrow ? .8 : 1) * (n === active ? 1.45 : 1)})`;
      n.el.style.opacity = n.kind === 'core' && active ? .7 : lit ? depth : depth * .45;
      n.el.style.zIndex = n === active ? 999 : Math.round((z2 + 2) * 100);
      n.el.classList.toggle('on', n === active);
      n.el.classList.toggle('lit', !!active && n.group === active.group);
    });

    ctx.clearRect(0, 0, w, h);
    links.forEach(([a, b], k) => {
      const m = nodes[a], n = nodes[b];
      const hot = active && (n === active || m === active || (a === 0 && b === active.hub));
      const depth = unit(((m.z + n.z) / 2 + 1.2) / 2.2);
      ctx.strokeStyle = hot ? '#c3002f' : `rgba(255,255,255,${(active ? .05 : .07) + depth * .16})`;
      ctx.lineWidth = hot ? 2.5 : 1;
      ctx.beginPath(); ctx.moveTo(m.x, m.y); ctx.lineTo(n.x, n.y); ctx.stroke();
      // 선을 따라 흐르는 신호
      if (!hot && k % 3) return;
      const t = (spin * (hot ? .8 : .3) + k * .137) % 1;
      ctx.fillStyle = hot ? '#fdf0f2' : `rgba(195,0,47,${.35 + depth * .65})`;
      ctx.beginPath(); ctx.arc(mix(m.x, n.x, t), mix(m.y, n.y, t), hot ? 3.5 : 2, 0, 7); ctx.fill();
    });

    // 화면은 점에서 자라 나오고, 다음으로 넘어가면 점으로 돌아간다
    screens.forEach(x => {
      x.k += ((x === s ? 1 : 0) - x.k) * ease;
      const on = x.k > .02;
      x.fig.style.visibility = on ? 'visible' : 'hidden';
      if (!on) return;
      const n = nodes[x.node];
      const tx = narrow ? w * .5 : w * .72, tyy = narrow ? h * .73 : h * .53;
      const px = mix(n.x, tx, x.k), py = mix(n.y, tyy, x.k);
      x.fig.style.opacity = unit(x.k * 1.6);
      x.fig.style.transform = `translate(${px}px,${py}px) translate(-50%,-50%) perspective(1200px) rotateY(${(1 - x.k) * -50 - (narrow ? 0 : 9)}deg) scale(${mix(.06, 1, x.k)})`;
      if (x === s) {
        ctx.strokeStyle = 'rgba(195,0,47,.55)'; ctx.lineWidth = 2;
        ctx.beginPath(); ctx.moveTo(n.x, n.y); ctx.quadraticCurveTo(mix(n.x, px, .5), n.y, px, py); ctx.stroke();
      }
    });
    raf = requestAnimationFrame(frame);
  };

  new ResizeObserver(resize).observe(orbit);
  new IntersectionObserver(([e]) => {
    if (e.isIntersecting && !raf) raf = requestAnimationFrame(frame);
    if (!e.isIntersecting && raf) {
      cancelAnimationFrame(raf); raf = 0; current = -2;
      screens.forEach(x => x.fig.querySelector('video').pause());
    }
  }).observe(section);
})();
