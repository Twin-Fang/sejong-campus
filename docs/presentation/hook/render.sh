#!/bin/sh
# hook.html을 30fps로 찍어 hook.mp4를 만든다
set -e
cd "$(dirname "$0")"
rm -rf frames && mkdir frames
{ printf 'const dir = "%s";\n' "$PWD"; cat <<'JS'
const fs = await import("fs");
const task = await createTaskSpace("sejong hook render");
const page = task.page("p1");
await page.cdp("Emulation.setDeviceMetricsOverride", { width: 1920, height: 1080, deviceScaleFactor: 1, mobile: false });
await page.goto("file://" + dir + "/hook.html");
await page.waitForFunction(() => window.ready === true && document.images[0].complete);
const n = Math.round((await page.evaluate(() => window.DURATION)) * 30);
for (let i = 0; i < n; i++) {
  await page.evaluate((t) => window.render(t), i / 30);
  const { data } = await page.cdp("Page.captureScreenshot", { format: "jpeg", quality: 92 });
  fs.writeFileSync(`${dir}/frames/${String(i).padStart(4, "0")}.jpg`, Buffer.from(data, "base64"));
}
console.log("frames", n);
await task.finish({ keep: [] });
JS
} | ego-browser nodejs
ffmpeg -y -loglevel error -framerate 30 -i frames/%04d.jpg -c:v libx264 -crf 20 -pix_fmt yuv420p -movflags +faststart hook.mp4
