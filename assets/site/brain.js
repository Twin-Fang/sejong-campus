// 기능을 다 펼쳐 보이다가, 스크롤하면 아이콘들이 날아가 3D 브레인이 되고, 하나씩 다가가 화면을 꺼내 보인다.
// 기능 이름과 아이콘은 .all 목록에서, 영상은 .live의 figure에서 가져온다. 기능이 늘면 목록에만 더하면 된다.
// 움직임을 끄면 .all 목록과 figure가 그대로 보인다.
(() => {
  if (!document.documentElement.classList.contains('mo')) return;
  const section = document.querySelector('.live');
  const el = (tag, cls, html = '') => Object.assign(document.createElement(tag), { className: cls, innerHTML: html });
  const unit = v => Math.min(1, Math.max(0, v));
  const mix = (a, b, t) => a + (b - a) * t;
  const inOut = t => t < .5 ? 4 * t * t * t : 1 - (-2 * t + 2) ** 3 / 2;
  const out = t => 1 - (1 - t) ** 3;
  // 새로고침해도 같은 자리로 튀게, 난수 대신 순번으로 만든 값
  const noise = n => { const v = Math.sin(n * 12.9898) * 43758.5453; return v - Math.floor(v); };

  const groups = [...document.querySelectorAll('.all .group')].map(g => ({
    name: g.querySelector('h3').textContent,
    items: [...g.querySelectorAll('li')].map(li => ({
      name: li.querySelector('b').textContent,
      about: li.querySelector('span').textContent,
      icon: li.querySelector('.ic').outerHTML,
    })),
  }));
  const clips = new Map([...section.querySelectorAll('figure')].map(f => [f.dataset.node, f]));
  // 화면을 꺼내 보이는 순서
  const tour = ['맞는 공지', '게시판', '질문', '시간표 짜기', '수강신청 연습', '교내 식당', '지도', '같이 하기', '장터', '할 일'].filter(n => clips.has(n));
  // 갈래를 넘어 이어지는 기능. "다 연결돼 있다"를 보여 주는 선이다
  const across = [['맞는 공지', '질문'], ['맞는 공지', '저장한 공지'], ['약속', '채팅'], ['장터', '채팅'], ['같이 하기', '채팅'], ['시간표 짜기', '내 과목'], ['시간표 짜기', '강의평'], ['지도', '행사'], ['지도', '교내 식당'], ['할 일', '친구'], ['질문', '저장한 공지'], ['내 브레인', '질문'], ['미니게임', '친구'], ['연구실 모집', '질문'], ['동아리', '행사'], ['내 과목', '할 일']];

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
  // 점등 순서와 폭발 방향은 점마다 고정이다
  nodes.forEach((n, i) => {
    const turn = i * 2.39996, far = .35 + noise(i + 7) * .65;
    n.icon = n.el.querySelector('i');
    n.burst = [Math.cos(turn) * far, Math.sin(turn) * far, noise(i + 31)];
    n.turn = noise(i + 3) > .5 ? 1 : -1;
    n.wait = noise(i + 17);
    n.order = 0;
    n.trail = [];
  });
  const screens = tour.map(name => ({ node: find(name), fig: clips.get(name), web: !!clips.get(name).querySelector('.browser'), k: 0 }));
  orbit.append(canvas, layer, cap, ...screens.map(s => s.fig));
  section.replaceChildren(orbit);
  section.classList.add('graph');
  document.querySelector('.all').hidden = true;
  // 스크롤 한 칸 단위: 펼친 목록 → 브레인으로 모임 → 전체 → 기능 하나씩 → 끝
  // STEP은 기능 하나에 머무는 스크롤 칸 수다. 그동안 스크롤한 만큼 폰 화면이 움직인다
  const HOLD = .8, MORPH = 3.2, FOLD = 1.2, STEP = 2.2, TOUR = HOLD + MORPH + 1, units = TOUR + tour.length * STEP + 1 + FOLD;
  section.style.height = `calc(${units * 62}svh + 100svh)`;

  const ctx = canvas.getContext('2d');
  let w = 0, h = 0, yaw = .6, pitch = -.15, zoom = 1, focus = 0, morph = 0, current = -1, raf = 0, last = 0, spin = 0;
  const resize = () => {
    const d = devicePixelRatio || 1;
    w = orbit.clientWidth; h = orbit.clientHeight;
    canvas.width = w * d; canvas.height = h * d;
    ctx.setTransform(d, 0, 0, d, 0, 0);
    spread();
  };
  const spread = () => {
    const narrow = w < 761, cols = narrow ? 6 : 9, side = narrow ? 0 : 110, head = narrow ? 18 : 0, gap = narrow ? 4 : 8;
    const width = Math.min(w - (narrow ? 16 : 48), 1180), left = (w - width) / 2, top = narrow ? 122 : 150;
    const hubs = nodes.filter(n => n.kind === 'hub');
    const members = hubs.map(hub => nodes.filter(n => n.kind === 'leaf' && n.group === hub.group));
    const rows = members.reduce((n, list) => n + Math.ceil(list.length / cols), 0);
    const row = Math.min(92, (h - top - 12 - hubs.length * (head + gap)) / rows), cell = (width - side) / cols;
    orbit.style.setProperty('--cell', `${cell - 4}px`);
    let y = top;
    hubs.forEach((hub, g) => {
      hub.gx = narrow ? left + 34 : left + 46; hub.gy = y + (narrow ? head / 2 : row / 2);
      y += head;
      members[g].forEach((n, i) => { n.gx = left + side + cell * (i % cols + .5); n.gy = y + row * (Math.floor(i / cols) + .5); });
      y += row * Math.ceil(members[g].length / cols) + gap;
    });
    nodes.forEach(n => { if (n.kind !== 'core') n.order = unit((n.gx / w + n.gy / h) / 2); });
  };
  const scrolled = () => {
    const r = section.getBoundingClientRect(), top = document.querySelector('.top').offsetHeight;
    return unit((top - r.top) / (r.height - orbit.offsetHeight)) * units;
  };
  // 0 펼친 목록, 1 전체 브레인, 2부터 기능 하나씩, 마지막은 끝
  const stepAt = u => u < HOLD + MORPH ? 0 : u < TOUR ? 1 : Math.min(tour.length + 2, 2 + Math.floor((u - TOUR) / STEP));
  // 통째로 받아 두어야 되감기와 건너뛰기가 끊기지 않는다(범위 요청이 안 되는 서버에서도)
  const load = x => {
    if (!x || x.loaded) return;
    x.loaded = true;
    const video = x.fig.querySelector('video');
    fetch(video.getAttribute('src')).then(r => r.ok ? r.blob() : Promise.reject(r.status)).then(blob => {
      video.preload = 'auto';
      video.src = URL.createObjectURL(blob);
      // iOS는 한 번 재생해야 멈춘 영상의 장면을 그린다
      video.play().then(() => video.pause()).catch(() => {});
    }).catch(() => { x.loaded = false; });
  };
  const show = step => {
    current = step;
    const s = screens[step - 2];
    [s, screens[step - 1], screens[step - 3]].forEach(load);
    if (s) s.at = null;
    cap.classList.remove('cappop');
    void cap.offsetWidth;
    cap.classList.add('cappop');
    cap.classList.toggle('mid', !s);
    const say = (a, b, c) => { tag.textContent = a; title.innerHTML = b; about.textContent = c; };
    if (s) say(`${s.web ? '웹' : '앱'} · ${groups[nodes[s.node].group].name}`, s.fig.querySelector('figcaption').textContent, nodes[s.node].about);
    else if (step === 0) say('', '뭘 좋아할지 몰라서 <br>다 준비해 봤어요!', '');
    else if (step === 1) say('', '전부 이어져 있어요', '자주 쓰는 것부터 꺼내 보여 드릴게요');
    else say('앱과 웹', '한 계정으로 이어서 써요', '앱에서도 웹에서도 하나의 캠퍼스 브레인에서 만나요');
  };

  const frame = now => {
    const dt = Math.min(.05, (now - last) / 1000 || .016);
    last = now;
    const u = scrolled(), step = stepAt(u);
    if (step !== current) show(step);
    const s = screens[step - 2], ease = 1 - Math.pow(.002, dt);
    spin += dt;
    // 고른 점이 앞으로 오게 돌린다. 고른 것이 없으면 천천히 돈다
    let ty = yaw + dt * .22, tp = -.18 + Math.sin(spin * .4) * .06;
    if (s) {
      const [x, y, z] = nodes[s.node].at;
      ty = -Math.atan2(x, z) + Math.sin(spin * .7) * .08;
      tp = Math.atan2(y, Math.hypot(x, z)) + (w < 761 ? .32 : .3); // 가운데 로고와 위쪽 제목을 모두 가리지 않는 높이
    }
    yaw += Math.atan2(Math.sin(ty - yaw), Math.cos(ty - yaw)) * (s ? ease : 1);
    pitch += (tp - pitch) * ease;
    focus += ((s ? 1 : 0) - focus) * ease;
    zoom += ((s ? 1.18 : 1) - zoom) * ease;
    // 전환은 조금 더 묵직하게 따라가야 휠이 끊겨도 장면이 이어진다
    morph += (unit((u - HOLD) / MORPH) - morph) * (1 - Math.pow(.02, dt));
    if (morph > .999) morph = 1;
    // 물결 → 폭발 → 암전 → 점등
    const wave = unit(morph / .18);
    const dusk = unit((morph - .18) / .22);
    const spark = unit((morph - .62) / .38);
    orbit.classList.toggle('grid', morph < .3);
    orbit.classList.toggle('fly', morph > .16 && morph < .88);
    orbit.style.background = `rgb(${[26, 28, 32].map(v => Math.round(mix(255, v, dusk)))})`;
    const fold = inOut(unit((u - (units - FOLD)) / FOLD));
    cap.style.opacity = (step === 0 ? 1 - unit((morph - .14) / .1) : 1) * (1 - unit(fold * 2));

    const narrow = w < 761;
    const base = (narrow ? Math.min(w * .36, h * .21) : Math.min(w * .27, h * .38)) * mix(2.2, 1, inOut(unit((morph - .5) / .5)));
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
      n.z = z2;
      const lit = !active || n === active || i === 0 || i === active.hub;
      const depth = .28 + .72 * unit((z2 + 1) / 2);
      const size = p * (narrow ? .8 : 1) * (n === active ? 1.45 : 1);
      n.el.style.zIndex = n === active ? 999 : Math.round((z2 + 2) * 100);
      n.el.classList.toggle('on', n === active);
      n.el.classList.toggle('lit', !!active && n.group === active.group);
      n.x = mix(n.x, w / 2, fold); n.y = mix(n.y, h / 2, fold);
      if (n.kind === 'core') {
        // 가운데 로고는 마지막에 튀어 오르며 켜진다
        const c = unit((morph - .6) / .14), pop = c ? 1 + 2.7 * (c - 1) ** 3 + 1.7 * (c - 1) ** 2 : 0;
        n.el.style.transform = `translate(${n.x}px,${n.y}px) translate(-50%,-50%) scale(${pop * p * (1 - fold)})`;
        n.el.style.opacity = c * (active ? .7 : 1);
        return;
      }
      const glow = Math.sin(Math.PI * unit(wave * 1.8 - n.order * .8));
      const b = out(unit((morph - .17 - n.order * .09) / .27));
      const g = inOut(unit((morph - .5 - n.wait * .1) / .34));
      const [bx, by, bz] = n.burst;
      const near = narrow ? .5 + bz * 1.5 : .45 + bz * bz * 2.6;
      // 흩어진 채 스크롤을 멈춰도 얼어 보이지 않게 천천히 떠다닌다
      const drift = b * (1 - g) * 14;
      n.x = mix(mix(n.gx, w * .5 + bx * w * .55, b), n.x, g) + Math.sin(spin * .9 + i) * drift;
      n.y = mix(mix(n.gy, h * .55 + by * h * .55, b), n.y, g) + Math.cos(spin * .7 + i * 2) * drift;
      const scale = mix(mix(1 + glow * .3, near, b), size, g) * (1 - fold);
      n.el.style.transform = `translate(${n.x}px,${n.y}px) translate(-50%,-50%) scale(${scale}) perspective(500px) rotateY(${b * 360 * n.turn}deg) rotateZ(${Math.sin(Math.PI * b) * 28 * n.turn}deg)`;
      const final = lit ? depth : depth * .45;
      if (n.kind === 'hub') {
        n.el.style.opacity = Math.max(1 - unit((morph - .16) / .05), unit((morph - .82) / .12) * final);
        return;
      }
      n.el.style.opacity = mix(mix(1, .45 + .55 * unit(near), b), final, g);
      n.icon.style.boxShadow = glow > .02 ? `0 0 0 ${glow * 5}px rgb(195 0 47/.25),0 0 ${glow * 26}px ${glow * 6}px rgb(195 0 47/.55)` : '';
      // 선이 닿기 전에는 꺼져 있다가, 닿는 순간 켜진다
      n.lit = unit((spark - .22 - n.order * .45) / .26);
      const dim = morph > .55 && n.lit < 1;
      n.el.classList.toggle('dim', dim);
      n.el.classList.toggle('fresh', !dim && morph > .7 && morph < 1);
      n.trail = [[n.x, n.y], ...n.trail.slice(0, 7)];
    });

    ctx.clearRect(0, 0, w, h);
    // 날아가는 동안의 빛 꼬리
    if (morph > .17 && morph < .92) {
      ctx.lineCap = 'round';
      nodes.forEach(n => {
        if (n.kind !== 'leaf') return;
        n.trail.slice(1).forEach(([x, y], k) => {
          const [px, py] = n.trail[k];
          ctx.strokeStyle = `rgba(195,0,47,${.6 * (1 - k / 7)})`;
          ctx.lineWidth = 7 * (1 - k / 8);
          ctx.beginPath(); ctx.moveTo(px, py); ctx.lineTo(x, y); ctx.stroke();
        });
      });
    }
    // 로고가 켜질 때 번지는 빛과 고리
    const ring = unit((morph - .62) / .26);
    if (ring > 0 && ring < 1) {
      const reach = out(ring) * Math.max(w, h) * .7;
      const light = ctx.createRadialGradient(cx, cy, 0, cx, cy, Math.max(1, reach));
      light.addColorStop(0, `rgba(195,0,47,${.55 * (1 - ring)})`);
      light.addColorStop(1, 'rgba(195,0,47,0)');
      ctx.fillStyle = light; ctx.fillRect(0, 0, w, h);
      ctx.strokeStyle = `rgba(253,240,242,${.7 * (1 - ring)})`; ctx.lineWidth = 2;
      ctx.beginPath(); ctx.arc(cx, cy, reach, 0, 7); ctx.stroke();
    }
    links.forEach(([a, b], k) => {
      const m = nodes[a], n = nodes[b];
      // 가운데 → 갈래 → 기능 → 갈래를 넘는 선 차례로 그어진다
      const drawn = a === 0 ? unit(spark / .3) : m.kind === 'hub' ? n.lit : unit((spark - .72) / .28);
      if (morph < .6 || drawn <= 0) return;
      const hot = active && (n === active || m === active || (a === 0 && b === active.hub));
      const depth = unit(((m.z + n.z) / 2 + 1.2) / 2.2);
      const ex = mix(m.x, n.x, drawn), ey = mix(m.y, n.y, drawn);
      ctx.strokeStyle = hot || drawn < 1 ? '#c3002f' : `rgba(255,255,255,${(active ? .05 : .07) + depth * .16})`;
      ctx.lineWidth = hot || drawn < 1 ? 2.5 : 1;
      ctx.beginPath(); ctx.moveTo(m.x, m.y); ctx.lineTo(ex, ey); ctx.stroke();
      if (drawn < 1) {
        ctx.fillStyle = '#fdf0f2';
        ctx.beginPath(); ctx.arc(ex, ey, 3, 0, 7); ctx.fill();
        return;
      }
      // 선을 따라 흐르는 신호
      if (!hot && k % 3) return;
      const t = (spin * (hot ? .8 : .3) + k * .137) % 1;
      ctx.fillStyle = hot ? '#fdf0f2' : `rgba(195,0,47,${.35 + depth * .65})`;
      ctx.beginPath(); ctx.arc(mix(m.x, n.x, t), mix(m.y, n.y, t), hot ? 3.5 : 2, 0, 7); ctx.fill();
    });

    ctx.globalAlpha = 1;
    // 스크롤한 만큼 화면이 넘어간다. 올리면 거꾸로 돌아간다
    if (s) {
      const video = s.fig.querySelector('video');
      if (video.readyState) {
        const p = unit(((u - TOUR) / STEP - (step - 2) - .08) / .84), to = p * (video.duration - .05);
        s.at = s.at === null ? to : s.at + (to - s.at) * (1 - Math.pow(.001, dt));
        if (!video.seeking && Math.abs(video.currentTime - s.at) > 1 / 30) video.currentTime = s.at;
      }
    }
    // 접힐 때는 선과 신호도 함께 옅어진다
    canvas.style.opacity = 1 - fold;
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
      cancelAnimationFrame(raf); raf = 0; current = -1;
    }
  }).observe(section);
})();
