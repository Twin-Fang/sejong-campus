// 학교 페이지 HTML에서 신청할 수 있는 글을 뽑는다. 네트워크는 run.mjs가 맡고 여기는 글자만 다룬다.
// 본교·학과·SW중심대학 누리집은 같은 게시판 프로그램을 쓴다(목록은 b-title과 b-date, 본문은 b-content-box).
const ENTITY = { amp: "&", lt: "<", gt: ">", quot: '"', nbsp: " ", middot: "·", lsquo: "‘", rsquo: "’", ldquo: "“", rdquo: "”", hellip: "…", ndash: "–", sim: "~" };
const decode = (s) => s.replace(/&(#x?[\da-f]+|\w+);/gi, (m, e) => e[0] === "#" ? String.fromCodePoint(e[1].toLowerCase() === "x" ? parseInt(e.slice(2), 16) : +e.slice(1)) : ENTITY[e] ?? m);
export const text = (html) => decode(html.replace(/<(script|style)[\s\S]*?<\/\1>|<!--[\s\S]*?-->/g, " ").replace(/<[^>]+>/g, " ")).replace(/\s+/g, " ").trim();

const iso = (y, m, d) => {
  const t = new Date(Date.UTC(y, m - 1, d));
  return t.getUTCMonth() === m - 1 && t.getUTCDate() === d ? t.toISOString().slice(0, 10) : null;
};
const addDays = (day, n) => new Date(Date.parse(day) + n * 86_400_000).toISOString().slice(0, 10);

/** 게시판 목록 → [{ no, title, posted }]. 고정 공지와 일반 줄이 겹치면 하나만 남긴다. */
export function parseList(html) {
  const rows = new Map();
  for (const tr of html.split(/<tr[\s>]/).slice(1)) {
    const no = /[?&;]articleNo=(\d+)/.exec(tr)?.[1], title = /class="b-title"[^>]*>([\s\S]*?)<\/span>/.exec(tr)?.[1] ?? /<a[^>]*title="([^"]*?)(?:\s*자세히 보기)?"/.exec(tr)?.[1];
    const day = /(20\d\d)\.(\d\d)\.(\d\d)/.exec(text(tr.slice(tr.indexOf("b-m-con") + 1)));
    if (no && title && day && !rows.has(no)) rows.set(no, { no, title: text(title), posted: `${day[1]}-${day[2]}-${day[3]}` });
  }
  return [...rows.values()];
}

/** 게시판 글 → 본문 글자 */
export function parseBody(html) {
  const from = html.indexOf('class="b-content-box"');
  if (from < 0) return "";
  const rest = html.slice(from + 22), end = rest.search(/class="b-(file-box|prev-box|next-box|btn-wrap)/);
  return text(end < 0 ? rest : rest.slice(0, end) + ">");
}

/** 두드림 첫 화면 → 프로그램. 한 프로그램이 주제마다 되풀이되므로 가장 늦게 닫히는 것 하나만 남긴다. */
export function parseDodream(html) {
  const rows = new Map();
  for (const b of html.split('data-role="item"').slice(1)) {
    const no = /\/program\/all\/view\/(\d+)/.exec(b)?.[1], title = /<b class="title">([\s\S]*?)<\/b>/.exec(b)?.[1], at = b.indexOf("신청:</span>");
    const [start, end] = at < 0 ? [] : [...b.slice(at, at + 1200).matchAll(/datetime="(\d{4}-\d\d-\d\d)/g)].map((m) => m[1]);
    if (!no || !title || !end || rows.get(no)?.applyEnd > end) continue;
    const point = /<i class="point">m<\/i>\s*(\d+)/.exec(b)?.[1];
    rows.set(no, { no, title: text(title), applyStart: start, applyEnd: end, mileage: point ? +point : null });
  }
  return [...rows.values()];
}

/** 연간 학사일정의 모든 일정. 날짜에 해가 없어서 달이 줄어들면 다음 해로 센다. */
export function parseSchedule(html) {
  let year = +(/selectedYear=(\d{4})"><span>연간일정/.exec(html)?.[1] ?? 0), last = 0;
  if (!year) return [];
  const rows = [];
  for (const [, date, name] of html.matchAll(/b-schedule-date[^>]*>\s*([\d.~\s]+?)\s*<\/div>\s*<div class="b-schedule-content">([\s\S]*?)<\/div>/g)) {
    const [m1, d1, m2 = m1, d2 = d1] = date.match(/\d+/g).map(Number);
    if (m1 < last) year++;
    last = m1;
    rows.push({ title: text(name), from: iso(year, m1, d1), to: iso(m2 < m1 ? year + 1 : year, m2, d2) });
  }
  return rows;
}

/** 학사일정 가운데 신청·등록 기간만. "지금 신청할 수 있어요"가 쓴다. */
export const parseCalendar = (html) => parseSchedule(html).filter((r) => /신청|등록$/.test(r.title)).map((r) => ({ title: r.title, applyStart: r.from, applyEnd: r.to }));

const D = String.raw`(?:['’‘]?(20\d\d|\d\d)\s*[.년/-]\s*)?(1[0-2]|0?[1-9])\s*[.월/-]\s*(3[01]|[12]\d|0?[1-9])(?!\d)\s*[.일]?`;
const GAP = String.raw`(?:\s*\([^)]{1,12}\))*\s*[,.]?\s*(?:\(?(?:오전|오후|낮|밤)?\s*\d{1,2}\s*(?:시|:\s*\d\d)\s*(?:\d{1,2}분)?\)?)?\s*(?:부터)?\s*`;
const KEY = /(?:신청|접수|모집|지원|응모|제출|등록|참가)\s*(?:서\s*제출\s*)?(?:기간|기한|마감\s*일?|일정|일시|일자|방법|서류)?/g;
const MONTHS = ["january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december"];

/**
 * 본문에서 신청 기간을 읽는다. 읽지 못하면 null이다. 틀린 날짜를 보여 주는 것보다 모른다고 하는 편이 낫다.
 * 한국어와 영어 본문의 마감이 다르면 이른 쪽을 쓴다(늦은 쪽을 믿고 놓치지 않게).
 */
export function findPeriod(body, posted) {
  const near = (y, m, d) => {
    const base = +posted.slice(0, 4), full = y ? (+y < 100 ? 2000 + +y : +y) : base, day = iso(full, +m, +d);
    return !y && day && day < addDays(posted, -60) ? iso(base + 1, +m, +d) : day;
  };
  const fits = (end) => end && end >= posted && end <= addDays(posted, 240);
  const range = new RegExp(`${D}${GAP}[~∼〜～–-]\\s*${D}`), dayOnly = new RegExp(`${D}${GAP}[~∼〜～–-]\\s*(3[01]|[12]\\d|0?[1-9])\\s*(?:일|\\()`), until = new RegExp(`(?:[~∼〜～]\\s*${D}|${D}${GAP}(?:까지|마감|한))`);
  const onlyDay = new RegExp(`^\\s*[:：]?\\s*${D}`), hits = [];
  for (const k of body.matchAll(KEY)) {
    // 열쇳말 바로 뒤만 본다. 면접·발표·행사처럼 다른 일정이 시작되면 거기서 끊는다
    const part = body.slice(k.index + k[0].length, k.index + k[0].length + 90).split(/면접|발표|행사|교육\s*기간|운영|활동\s*기간|근무|사용\s*기간|일시\s*:|대회/)[0];
    const strong = /기간|기한|마감|일정|일자/.test(k[0]);
    let m = range.exec(part), start = null, end = null;
    if (m) { start = near(m[1], m[2], m[3]); end = near(m[4] ?? (+m[5] >= +m[2] ? m[1] : m[1] && String(+m[1] + 1)), m[5], m[6]); }
    else if ((m = dayOnly.exec(part))) { start = near(m[1], m[2], m[3]); end = near(m[1], m[2], m[4]); }
    else if ((m = until.exec(part))) end = m[2] ? near(m[1], m[2], m[3]) : near(m[4], m[5], m[6]);
    // "접수마감일: 2027. 2. 15."처럼 날짜 하나만 적힌 마감
    else if (/마감\s*일?$/.test(k[0]) && (m = onlyDay.exec(part))) end = near(m[1], m[2], m[3]);
    if (fits(end) && (!start || start <= end)) hits.push({ applyStart: start, applyEnd: end, strong });
  }
  const hit = hits.find((h) => h.strong) ?? hits[0];
  if (!hit) return null;
  const en = /(?:application|registration)[^.]{0,120}?[~–-]\s*([a-z]+)\s+(\d{1,2}),?\s+(20\d\d)/i.exec(body), mo = en ? MONTHS.indexOf(en[1].toLowerCase()) + 1 : 0;
  const other = mo ? iso(+en[3], mo, +en[2]) : null;
  return { applyStart: hit.applyStart, applyEnd: fits(other) && other < hit.applyEnd ? other : hit.applyEnd };
}

/** 재학생이 신청할 것이 있는 글인지 제목으로 가른다. 결과 발표, 단순 안내, 졸업생만 받는 조교·교직원 모집은 뺀다. */
export const isCall = (title) => /모집|신청|접수|공모|선발|참가|참여|장학|경진|대회|챌린지|challenge|해커톤|채용|특강|캠프|인턴|추천/i.test(title) && !/결과|합격|시상식|발표\s*(안내|$)|수상|종료|취소|마감\s*(안내|\])|입찰|후기|선정자|배정|유의|졸업생 대상|자주 묻는|박람회|조교|강사|교원|교수\s*(?:초빙|채용)|계약직|교직원|행정인력/.test(title);

const KINDS = [
  ["GENERAL", /사무보조/], ["SCHOLARSHIP", /장학|근로|학자금/], ["STARTUP", /창업|스타트업/], ["CONTEST", /공모|경진|대회|해커톤|챌린지|challenge|콘테스트|인재페스티벌/i],
  ["INTERNSHIP", /인턴|현장실습|채용|취업|공채|일경험/], ["EXCHANGE", /교환학생|해외|파견|어학연수|방문학생|\bWEST\b|버디/], ["RESEARCH", /연구원|연구생|학부연구|연구실/],
  ["CLUB", /동아리|스터디|서포터즈|기자단|홍보대사/], ["ACADEMIC", /전과|복수|부전공|재수강|졸업|휴학|복학|수강신청|계절학기|전공배정|전공 신청|등록$/], ["EDUCATION", /교육|특강|TOPIK|토익|토플|자격|강좌|강의|수강생|아카데미|캠프|학습|부트캠프/i],
];
export const categoryOf = (title, fallback) => KINDS.find(([, re]) => re.test(title))?.[0] ?? fallback;

/** 화면에 보일 제목: 앞의 [부서] 말머리와 " / English" 뒤를 뗀다. "사무보조 모집"처럼 부서를 모르면 뜻이 없는 글에는 부서를 붙여 둔다. */
export function shortTitle(title) {
  const ko = title.split(/\s+\/\s+(?=[A-Za-z[(])/)[0].replace(/^(?:\s*(?:\[+[^\]]*\]+|★[^★]*★|【[^】]*】))+\s*/, "").replace(/^[^[\]]{1,30}\]\s*/, "").replace(/\s*\([A-Za-z][A-Za-z\s,.'&-]{12,}\)?\s*$/, "").trim();
  const team = /^\s*\[([^\]]*)\]/.exec(title)?.[1];
  return !ko ? title : team && /사무보조/.test(ko) && !ko.includes(team) ? `${team} ${ko}` : ko;
}

/** robots.txt에서 User-agent: * 규칙만 읽어 그 주소를 열어도 되는지 본다. 긴 규칙이 이기고, 길이가 같으면 허용이 이긴다. */
export function allowed(robots, path) {
  let mine = false, inRules = true, best = { len: -1, ok: true };
  for (const line of robots.split(/\r?\n/)) {
    const [, key, value] = /^\s*(user-agent|allow|disallow)\s*:\s*([^#]*?)\s*(?:#.*)?$/i.exec(line) ?? [];
    if (!key) continue;
    if (/user-agent/i.test(key)) { mine = (inRules ? false : mine) || value === "*"; inRules = false; continue; }
    inRules = true;
    if (!mine || !value) continue;
    const re = new RegExp("^" + value.replace(/[.+?^{}()|[\]\\]/g, "\\$&").replace(/\*/g, ".*").replace(/\$(?!$)/g, "\\$")), ok = /^allow/i.test(key);
    if (re.test(path) && (value.length > best.len || (value.length === best.len && ok))) best = { len: value.length, ok };
  }
  return best.ok;
}
