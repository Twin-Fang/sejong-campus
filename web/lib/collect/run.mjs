// 학교 글을 읽어 public/open.json으로 저장한다. 홈의 "지금 신청할 수 있어요"가 이 파일을 읽는다.
//   npm run collect              한 번
//   npm run collect -- --every 6  서버에서 6시간마다 되풀이
// robots.txt가 막는 주소는 읽지 않고, 사이트마다 Crawl-delay(없으면 3초)만큼 쉰다. 로그인이 필요한 쪽은 다루지 않는다.
import { mkdir, readFile, rename, writeFile } from "node:fs/promises";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { allowed, categoryOf, findPeriod, isCall, parseBody, parseCalendar, parseDodream, parseList, parseSchedule, shortTitle, text } from "./parse.mjs";
import { SOURCES } from "./sources.mjs";

const at = (p) => fileURLToPath(new URL(p, import.meta.url));
const OUT = at("../../public/open.json"), SCHEDULE = at("../../public/calendar.json"), CACHE = at("../../.collect/seen.json");
const AGENT = "notice-collector/0.1", DAY = 86_400_000;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const readJson = async (file, empty) => { try { return JSON.parse(await readFile(file, "utf8")); } catch (e) { if (e.code === "ENOENT") return empty; throw e; } };
// 쓰는 도중에 홈이 읽어도 깨진 파일을 보지 않게 옆에 쓰고 바꿔 끼운다
async function writeJson(file, data) { await mkdir(dirname(file), { recursive: true }); await writeFile(`${file}.tmp`, JSON.stringify(data, null, 1)); await rename(`${file}.tmp`, file); }

/** 한 사이트에 차례로, 간격을 두고 묻는다 */
async function client(origin) {
  const ask = (path) => fetch(origin + path, { headers: { "user-agent": AGENT }, signal: AbortSignal.timeout(30_000) });
  const r = await ask("/robots.txt");
  // 파일이 없으면(404) 막지 않은 것이다. 서버 오류면 모르는 것이라 이번에는 읽지 않는다
  if (r.status >= 500) throw new Error(`robots.txt ${r.status}`);
  const robots = r.ok ? await r.text() : "", gap = Math.max(3, +(/crawl-delay:\s*(\d+)/i.exec(robots)?.[1] ?? 0)) * 1000;
  return async (path) => {
    if (!allowed(robots, path)) throw new Error(`robots.txt가 막음: ${path}`);
    await sleep(gap);
    const res = await ask(path);
    if (!res.ok) throw new Error(`${res.status}: ${path}`);
    return res.text();
  };
}

async function readBoard(get, s, origin, seen, today) {
  const html = await get(`${s.path}?mode=list&articleLimit=10&article.offset=0`), list = parseList(html);
  if (!list.length && html.includes("등록된 글이 없습니다")) return [];
  if (!list.length) throw new Error("목록에서 글을 하나도 읽지 못함(쪽 구조가 바뀌었는지 확인)");
  const rows = [];
  for (const { no, title, posted } of list) {
    const age = (Date.parse(today) - Date.parse(posted)) / DAY;
    if (!isCall(title) || age > 90) continue;
    const path = `${s.path}?mode=view&articleNo=${no}`, url = origin + path;
    let known = seen[url];
    // 마감을 늘리는 일이 있어서 이틀이 지나면 본문을 다시 읽는다
    if (!known || known.title !== title || Date.now() - known.at > 2 * DAY) {
      try { known = { title, at: Date.now(), period: findPeriod(parseBody(await get(path)), posted) ?? findPeriod(title, posted) }; seen[url] = known; }
      catch (e) { console.error(`  글 하나를 건너뜀 ${url}: ${e.message}`); if (!known) continue; }
    }
    // 마감일을 읽지 못한 글은 언제 닫혔는지 모르므로 최근 3주 것만 보인다
    if (!known.period && age > 21) continue;
    rows.push({ title: shortTitle(title), category: categoryOf(title, s.category), mileage: null, applyStart: known.period?.applyStart ?? null, applyEnd: known.period?.applyEnd ?? null, url });
  }
  return rows;
}

const READ = {
  board: readBoard,
  dodream: async (get, s, origin) => parseDodream(await get("/")).map((p) => ({ title: shortTitle(p.title), category: categoryOf(p.title, s.category), mileage: p.mileage, applyStart: p.applyStart, applyEnd: p.applyEnd, url: `${origin}/ko/program/all/view/${p.no}` })),
  calendar: async (get, s, origin) => {
    const html = await get(s.path), all = parseSchedule(html);
    // 홈의 학사일정 구역은 모든 일정을 본다. 하나도 못 읽으면 앞서 쓴 파일을 둔다
    if (all.length) await writeJson(SCHEDULE, { collectedAt: new Date().toISOString(), rows: all });
    return parseCalendar(html).map((c) => ({ ...c, category: "ACADEMIC", mileage: null, url: origin + s.path }));
  },
};

export async function collect() {
  const began = Date.now(), today = new Date(began + 9 * 3_600_000).toISOString().slice(0, 10);
  const before = await readJson(OUT, { sources: {} }), seen = await readJson(CACHE, {}), sources = {};
  const hosts = Map.groupBy(SOURCES, (s) => s.origin);
  // 사이트끼리는 나란히, 한 사이트 안에서는 차례로
  await Promise.all([...hosts].map(async ([origin, list]) => {
    let get, down;
    try { get = await client(origin); } catch (e) { down = e; }
    for (const s of list) {
      const key = s.label;
      try {
        if (down) throw down;
        const rows = await READ[s.kind](get, s, origin, seen, today);
        sources[key] = { at: new Date().toISOString(), rows: rows.filter((r) => !r.applyEnd || r.applyEnd >= today).map((r) => ({ id: r.url === origin + s.path ? `${r.url}#${r.title}` : r.url, source: s.label, departments: s.departments ?? null, ...r })) };
        console.log(`${key}: ${sources[key].rows.length}건`);
      } catch (e) {
        // 한 곳이 실패해도 나머지는 돈다. 실패한 곳은 앞서 읽은 것을 그대로 둔다
        console.error(`${key}: 실패, 앞서 읽은 것을 둠 (${text(e.message)})`);
        if (before.sources[key]) sources[key] = before.sources[key];
      }
    }
  }));
  // 같은 글이 여러 곳에 올라오면 하나만. 학교 전체 글이 학과 글보다 앞선다
  const rows = [], titles = new Set();
  for (const s of SOURCES) for (const r of sources[s.label]?.rows ?? []) {
    const t = r.title.replace(/[\s()[\]]/g, "");
    if (titles.has(t)) continue;
    if (!s.departments) titles.add(t);
    rows.push(r);
  }
  await writeJson(CACHE, Object.fromEntries(Object.entries(seen).filter(([, v]) => Date.now() - v.at < 100 * DAY)));
  await writeJson(OUT, { collectedAt: new Date().toISOString(), rows, sources });
  console.log(`모두 ${rows.length}건, ${Math.round((Date.now() - began) / 1000)}초`);
}

const i = process.argv.indexOf("--every"), hours = i < 0 ? 0 : +process.argv[i + 1];
if (i >= 0 && !(hours >= 1)) throw new Error("--every 뒤에 1 이상의 시간을 적어 주세요");
do {
  try { await collect(); } catch (e) { if (!hours) throw e; console.error("이번 회차 실패:", e); }
  if (hours) await sleep(hours * 3_600_000);
} while (hours);
