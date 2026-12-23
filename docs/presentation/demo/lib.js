// ROOT(이 폴더)는 record.sh가 맨 앞에 붙인다
const fs = await import("node:fs");
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let task; try { task = await useTaskSpace("sejong mock"); } catch { task = await createTaskSpace("sejong mock"); }
const page = task.page("p1");
const W = 1440, H = 810;
await page.cdp("Emulation.setDeviceMetricsOverride", { width: W, height: H, deviceScaleFactor: 4 / 3, mobile: false });
await page.cdp("Emulation.setEmulatedMedia", { features: [{ name: "prefers-color-scheme", value: "light" }] });
await page.cdp("Emulation.setScrollbarsHidden", { hidden: true });
const ev = async (e) => { const r = await page.cdp("Runtime.evaluate", { expression: e, returnByValue: true, awaitPromise: true }); if (r.exceptionDetails) throw new Error(r.exceptionDetails.exception?.description || "eval"); return r.result?.value; };
const go = async (p, ms = 2500) => { await page.cdp("Page.navigate", { url: "http://localhost:3101" + p }); await sleep(ms); };
let mx = 720, my = 500;
const move = async (x, y, ms = 500) => { const n = Math.max(1, Math.round(ms / 33)), x0 = mx, y0 = my; for (let i = 1; i <= n; i++) { const t = i / n, k = t * t * (3 - 2 * t); mx = x0 + (x - x0) * k; my = y0 + (y - y0) * k; await page.cdp("Input.dispatchMouseEvent", { type: "mouseMoved", x: mx, y: my }); await sleep(20); } };
const tap = async (x, y) => { await move(x, y); await sleep(150); for (const type of ["mousePressed", "mouseReleased"]) await page.cdp("Input.dispatchMouseEvent", { type, x, y, button: "left", clickCount: 1 }); };
// 글자나 선택자로 보이는 요소를 찾아 화면 안으로 옮긴 뒤 좌표를 돌려준다
const find = async (q, nth = 0) => ev(`(async () => { const q = ${JSON.stringify(q)}; const css = q.startsWith("css:");
  const all = css ? [...document.querySelectorAll(q.slice(4))] : [...document.querySelectorAll('button,a,label,summary,[role=button],[role=radio],[role=tab],g')].filter(e => (e.textContent || e.getAttribute('aria-label') || '').trim().includes(q) || (e.getAttribute('aria-label')||'').includes(q)).sort((a, b) => ((a.textContent||'').trim() === q ? 0 : 1) - ((b.textContent||'').trim() === q ? 0 : 1));
  const vis = all.filter(e => { const r = e.getBoundingClientRect(); return r.width > 2 && r.height > 2; });
  const e = vis[${nth}]; if (!e) return null; let r = e.getBoundingClientRect();
  if (r.top < 80 || r.bottom > innerHeight - 90) { e.scrollIntoView({ block: "center", behavior: "smooth" }); await new Promise(z => setTimeout(z, 700)); r = e.getBoundingClientRect(); }
  return [r.x + r.width / 2, r.y + r.height / 2]; })()`);
const click = async (q, after = 1200, nth = 0) => { const p = await find(q, nth); if (!p) { console.log("NOT FOUND", q); return false; } await tap(p[0], p[1]); await sleep(after); return true; };
const type = async (text, per = 55) => { for (const ch of text) { await page.cdp("Input.insertText", { text: ch }); await sleep(per); } };
const enter = async () => { for (const t of ["keyDown", "keyUp"]) await page.cdp("Input.dispatchKeyEvent", { type: t, key: "Enter", code: "Enter", windowsVirtualKeyCode: 13, text: t === "keyDown" ? "\r" : undefined }); };
const scrollTo = async (y, ms = 1500) => ev(`new Promise(res => { const el = document.scrollingElement; const y0 = el.scrollTop, y1 = Math.min(${y}, el.scrollHeight - innerHeight), t0 = performance.now(); (function f() { const t = Math.min(1, (performance.now() - t0) / ${ms}); el.scrollTop = y0 + (y1 - y0) * (t < .5 ? 2*t*t : 1 - Math.pow(-2*t+2, 2)/2); t < 1 ? requestAnimationFrame(f) : res(el.scrollHeight); })(); })`);
const controls = async () => ev(`JSON.stringify([...document.querySelectorAll('button,a,label,[role=radio],[role=tab]')].filter(e=>e.getBoundingClientRect().width>2).map(e=>(e.getAttribute('aria-label')||e.textContent).trim().replace(/\\s+/g,' ').slice(0,28)).filter(Boolean))`);
