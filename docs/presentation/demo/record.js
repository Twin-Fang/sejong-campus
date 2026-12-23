// 목 서버(localhost:3101)를 눌러 가며 프레임과 자막을 frames.json에 남긴다. lib.js 뒤에 붙여서 돌린다.
const OUT = ROOT + "/frames";
fs.rmSync(OUT, { recursive: true, force: true }); fs.mkdirSync(OUT, { recursive: true });
await page.cdp("Emulation.setDeviceMetricsOverride", { width: W, height: 729, deviceScaleFactor: 4 / 3, mobile: false });
await page.cdp("Page.enable");
await page.cdp("Page.addScriptToEvaluateOnNewDocument", { source: `(()=>{const make=()=>{if(!document.documentElement||document.getElementById('demo-cur'))return;const c=document.createElement('div');c.id='demo-cur';const p=window.__cur||[-50,-50];c.style.cssText='position:fixed;width:26px;height:26px;margin:-13px 0 0 -13px;border-radius:50%;background:rgba(195,0,47,.35);border:2px solid #fff;box-shadow:0 0 0 1px rgba(26,28,32,.35);z-index:2147483647;pointer-events:none;transition:transform .15s;left:'+p[0]+'px;top:'+p[1]+'px';document.documentElement.appendChild(c)};addEventListener('mousemove',e=>{window.__cur=[e.clientX,e.clientY];make();const c=document.getElementById('demo-cur');if(c){c.style.left=e.clientX+'px';c.style.top=e.clientY+'px'}},true);addEventListener('mousedown',()=>{const c=document.getElementById('demo-cur');if(c){c.style.transform='scale(1.9)';setTimeout(()=>c.style.transform='',220)}},true);setInterval(make,300)})()` });

let rec = false, running = true, seg = 0, caption = "", n = 0; const frames = [];
const loop = (async () => { while (running) {
  if (!rec) { await sleep(40); continue; }
  const t = Date.now(), s = seg, c = caption;
  try { const r = await page.cdp("Page.captureScreenshot", { format: "jpeg", quality: 86 });
    if (rec && s === seg) { const f = String(n++).padStart(5, "0") + ".jpg"; fs.writeFileSync(`${OUT}/${f}`, Buffer.from(r.data, "base64")); frames.push({ f, t, seg: s, cap: c }); } } catch (e) { await sleep(100); }
  await sleep(30);
} })();
const start = () => { seg++; rec = true; };
const stop = async () => { rec = false; await sleep(150); };
const cap = (s) => { caption = s; };
const hold = (ms) => sleep(ms);
const open = async (p, ms = 3500) => { await stop(); await go(p, ms); start(); };
// 제목 글자를 위에서 100px 자리로 부드럽게 올린다
const to = async (text, ms = 1300) => { const y = await ev(`(() => { const e = [...document.querySelectorAll('h1,h2,h3')].find(x => x.textContent.includes(${JSON.stringify(text)}) && x.getBoundingClientRect().width > 0); return e ? e.getBoundingClientRect().top + document.scrollingElement.scrollTop - 100 : null; })()`); if (y === null) { console.log("NO HEADING", text); return; } await scrollTo(y, ms); };
const ask = async (q) => { await click("css:textarea", 300); await type(q, 70); await sleep(400); await enter(); };
const step = async (name, fn) => { try { await fn(); console.log("ok", name, frames.length); } catch (e) { console.log("FAIL", name, e.message); } };

await go("/", 2000); await ev(`sessionStorage.clear()`); await go("/", 6000);
for (const p of ["/login", "/search", "/knowledge", "/saved", "/me", "/map"]) await go(p, 1500);
await go("/", 6000);

await step("home-out", async () => {
  cap("로그인하지 않아도, 지금 캠퍼스에서 열리는 일을 지도로 볼 수 있어요"); start();
  await move(900, 300, 900); await hold(2600);
  cap("오늘 열리는 행사와 오늘 마감하는 공지를 먼저 보여 줘요"); await to("오늘의 캠퍼스"); await hold(3000);
  cap("지금 신청할 수 있는 공지만 마감이 가까운 순서로 모았어요"); await to("지금 신청할 수 있어요", 1800); await hold(3500);
});
await step("login", async () => {
  cap("학교 포털 계정으로 로그인해요. 비밀번호는 저장하지 않아요"); await open("/login", 3500); await hold(1200);
  await click("css:input[name=studentId]", 200); await type("20000001", 70);
  await click("css:input[name=password]", 200); await type("password1", 60); await hold(400);
  await click("css:button[type=submit]", 1800);
  cap("저장할 정보를 먼저 알려 주고 동의를 받아요"); await hold(2600); await click("동의하고 계속하기", 1500);
  cap("관심 분야를 고르면, 그 소식을 먼저 챙겨 줘요"); await click("장학금", 500); await click("공모전·해커톤", 500); await click("해외연수·교환학생", 900); await click("다음", 1200);
  cap("평점과 어학 점수를 넣으면 지원 자격까지 확인해 줘요"); await hold(2500); await click("다음", 1200);
  cap("하고 싶은 일을 적으면 그에 맞춰 추천해요"); await click("css:input[name=goal]", 200); await type("백엔드 개발자", 90); await click("다음", 2500);
  await hold(1500); await click("시작하기", 300); await stop(); await sleep(4000); start();
});
await step("home-in", async () => {
  cap("오늘 마감과 지원할 수 있는 공지 수를 바로 알려 줘요"); await move(520, 260, 700); await hold(3200);
  cap("관심 분야와 지원 조건, 마감을 보고 나에게 맞는 공지를 골라요"); await to("나에게 맞는 공지", 1800); await hold(2500);
  await click("지원할 수 있어요 3", 1800); await click("모두 5", 800);
  cap("학교 밖 공모전과 대외활동도, 추천하는 이유와 함께 보여 줘요"); await to("학교 밖 공모전", 1600); await hold(3500);
});
await step("notice", async () => {
  await to("나에게 맞는 공지", 900); await click("2027 겨울 SW 캠프", 400); await stop(); await sleep(2500); start();
  cap("지원 조건을 한 줄씩, 원문 근거와 함께 판정해요"); await hold(4000);
  cap("복수 과정이면 과정마다 지원할 수 있는지 알려 줘요"); await scrollTo(380, 1500); await hold(3000);
  cap("신청 기간, 장소, 낼 서류까지 정리해 줘요"); await scrollTo(900, 1500); await hold(2500); await scrollTo(0, 800);
});
await step("ask-exchange", async () => {
  cap("궁금한 건 그냥 물어보면 돼요"); await click("질문", 500); await stop(); await go("/search", 3000); start(); await hold(600);
  await ask("교환학생 정보 관련해서 정리해줘"); await hold(3400);
  cap("국문과 영문의 마감일이 서로 다른 것까지 짚어 줘요"); await hold(5500);
  cap("문장마다 번호가 달려 있어, 원문을 바로 확인할 수 있어요"); await click("출처 5", 2500);
  await scrollTo(99999, 1500); await hold(3000);
});
await step("ask-week", async () => {
  cap("“이번 주 마감”처럼 날짜 조건이 있는 질문도 알아들어요"); await ask("이번 주에 마감하는 장학금 알려줘"); await hold(6500); await scrollTo(99999, 1300); await hold(2000);
});
await step("ask-notfound", async () => {
  cap("근거가 없으면 지어내지 않고, 찾지 못했다고 말해요"); await ask("기숙사 통금 몇 시야?"); await hold(3800); await scrollTo(99999, 1000); await hold(2500);
});
await step("ask-prof", async () => {
  cap("관심 분야에 맞는 교수님과 연구실도 찾아 줘요"); await ask("클라우드 연구하는 교수님 알려줘"); await hold(3800); await scrollTo(99999, 1200); await hold(3000);
});
await step("knowledge", async () => {
  await stop(); await go("/knowledge", 3500); start();
  cap("저장하거나 열어 본 공지가, 나를 중심으로 이어져요"); await move(900, 380, 900); await hold(3500);
  cap("지원 자격: 지금 지원할 수 있는 공지만 모아 봐요"); await click("지원 자격", 3200);
  cap("낼 서류: 서류 하나로 낼 수 있는 곳이 보여요"); await click("낼 서류", 3200);
  cap("마감: 언제까지 내야 하는지 한눈에 봐요"); await click("마감", 2800);
  await click("관심", 800); await click("갈래", 2800);
});
await step("saved", async () => {
  cap("저장한 공지는 마감이 가까운 순서로 챙겨 줘요"); await click("저장", 400); await stop(); await sleep(2000); start(); await hold(3500);
});
await step("me", async () => {
  cap("성적과 시간표, 지원 조건에 쓰는 정보를 한곳에서 관리해요"); await click("내 정보", 400); await stop(); await sleep(2500); start(); await hold(2500);
  await scrollTo(500, 1500); await hold(1800);
  cap("역량 점수는 다른 학생의 평균과 견줘 볼 수 있어요"); await to("내 역량 점수", 1500); await hold(2000); await scrollTo(1600, 1500); await hold(1800);
});
await step("map", async () => {
  await stop(); await go("/map", 6000); start();
  cap("행사와 공지를 3D 캠퍼스 지도에서 확인해요"); await hold(2500);
  await click("겨울 음악회", 3000);
  cap("지하철역, 정문, 후문에서 가는 길과 걷는 시간을 알려 줘요"); await click("어린이대공원역에서", 3800);
  await click("정문에서", 2500);
  cap("2D와 3D로 돌려 볼 수 있어요"); await click("2D", 2500); await click("3D", 2500);
});
await stop(); running = false; await loop;
fs.writeFileSync(`${OUT}/../frames.json`, JSON.stringify(frames));
console.log("frames", frames.length);
