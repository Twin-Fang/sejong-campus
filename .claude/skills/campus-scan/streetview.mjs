// 네이버 지도 거리뷰를 창 없이 열어, 지점마다 동서남북 네 장을 한 장으로 묶어 저장한다.
// 쓰는 법: node streetview.mjs <저장할 폴더> '[["이름", 동쪽 미터, 남쪽 미터], ...]'   (좌표는 캠퍼스 가운데 37.5503, 127.0731 기준)
// 사진은 보고 판단하는 데만 쓴다. 저장소나 서비스에 넣지 않는다.
import { chromium } from "../../../web/node_modules/playwright/index.mjs";
import fs from "node:fs";
const out = process.argv[2], pts = JSON.parse(process.argv[3]);
const b = await chromium.launch();
const p = await b.newPage({ viewport: { width: 1500, height: 1000 }, locale: "ko-KR" });
const g = await b.newPage({ viewport: { width: 1500, height: 1000 } });
let first = true;
for (const [tag, x, y] of pts) {
  const lng = (127.0731 + x / 88300).toFixed(6), lat = (37.5503 - y / 111000).toFixed(6);
  await p.goto(`https://map.naver.com/p?c=${lng},${lat},18,0,0,0,dh`, { waitUntil: "domcontentloaded" });
  await p.waitForTimeout(4500);
  await p.getByRole("button", { name: /거리뷰/ }).first().click({ timeout: 5000 }).catch(() => {});
  await p.waitForTimeout(1500);
  // 처음 한 번 뜨는 "거리뷰 설정" 창을 닫는다
  if (first) { await p.mouse.click(750, 587); await p.waitForTimeout(1500); first = false; }
  // 어디를 눌러도 지도 가운데에서 가장 가까운 거리뷰가 열린다. 그래서 지도 가운데를 원하는 지점에 맞춰 둔다
  await p.mouse.click(975, 500); await p.waitForTimeout(4000);
  const id = (p.url().match(/[?&]p=([^,&]+)/) || [])[1];
  if (!id) { console.log(tag, "거리뷰 없음"); continue; }
  const shots = [];
  for (const [d, pan] of [["N", 0], ["E", 90], ["S", 180], ["W", -90]]) {
    await p.goto(`https://map.naver.com/p?c=18.00,0,0,0,adh&p=${id},${pan},8,90,Float`, { waitUntil: "domcontentloaded" });
    await p.waitForTimeout(5500);
    shots.push([d, (await p.screenshot()).toString("base64")]);
  }
  await g.setContent(`<body style="margin:0;display:grid;grid-template-columns:1fr 1fr;background:#000">${shots.map(([d, img]) => `<div style="position:relative"><img src="data:image/png;base64,${img}" style="width:750px;height:500px;display:block"><b style="position:absolute;left:8px;top:8px;background:#c00;color:#fff;padding:2px 8px;font:bold 20px sans-serif">${tag} ${d}</b></div>`).join("")}</body>`);
  fs.mkdirSync(out, { recursive: true });
  await g.screenshot({ path: `${out}/${tag}.png` });
  console.log(tag, id);
}
await b.close();
