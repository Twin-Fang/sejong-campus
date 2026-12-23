// 본교 게시판 하나의 제목과 게시일을 web/.collect/<이름>-history.jsonl에 모은다. 화면에는 개수만 낸다.
// 실행: node docs/experiments/collect_board.mjs 7 scholarship (10초 간격, 장학 15분, 국제교류 40분쯤)
import { mkdir, writeFile } from "node:fs/promises";
import { allowed, parseList } from "../../web/lib/collect/parse.mjs";

const OUT = new URL("../../web/.collect/", import.meta.url);
const [board, name] = process.argv.slice(2);
if (!/^[1-8]$/.test(board ?? "") || !/^[a-z]+$/.test(name ?? "")) throw new Error("쓰는 법: node collect_board.mjs <게시판 번호> <영문 이름>");
const origin = "https://www.sejong.ac.kr", path = `/kor/intro/notice${board}.do`;
const ask = (p) => fetch(origin + p, { headers: { "user-agent": "notice-collector/0.1" }, signal: AbortSignal.timeout(30_000) });

const r = await ask("/robots.txt");
if (!r.ok) throw new Error(`robots ${r.status}`);
const robots = await r.text(), gap = Math.max(3, +(/crawl-delay:\s*(\d+)/i.exec(robots)?.[1] ?? 0)) * 1000;

const rows = new Map(), failed = [];
let last = 0;
for (let o = 0; o <= last; o += 10) {
  const p = `${path}?mode=list&articleLimit=10&article.offset=${o}`;
  if (!allowed(robots, p)) throw new Error("robots.txt가 막음");
  await new Promise((done) => setTimeout(done, gap));
  try {
    const res = await ask(p);
    if (!res.ok) throw new Error(`${res.status}`);
    const html = await res.text(), list = parseList(html);
    if (!list.length) throw new Error("빈 목록");
    if (o === 0) last = Math.max(0, ...[...html.matchAll(/article\.offset=(\d+)/g)].map((m) => +m[1]));
    for (const x of list) rows.set(x.no, x);
  } catch (e) {
    if (o === 0) throw e;
    failed.push([o, e.message]);
  }
}

const all = [...rows.values()].sort((a, b) => a.posted.localeCompare(b.posted));
await mkdir(OUT, { recursive: true });
await writeFile(new URL(`${name}-history.jsonl`, OUT), all.map((x) => JSON.stringify(x)).join("\n") + "\n");
console.log(JSON.stringify({ total: all.length, failed, first: all[0]?.posted, newest: all.at(-1)?.posted }));
