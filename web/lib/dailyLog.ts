import { appendFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { stripVTControlCharacters } from "node:util";

/** 웹 서버가 화면에 남기는 로그를 연/월/일.log 파일로도 쌓는다. */
export function writeDailyLog(root: string) {
  for (const stream of [process.stdout, process.stderr]) {
    const write = stream.write.bind(stream) as typeof stream.write;
    let failed = false;
    stream.write = ((chunk: string | Uint8Array, ...rest: []) => {
      try {
        const text = stripVTControlCharacters(typeof chunk === "string" ? chunk : Buffer.from(chunk).toString("utf8"));
        const [date, time] = new Date().toLocaleString("sv-SE", { timeZone: "Asia/Seoul" }).split(" ");
        const path = join(root, `${date.replaceAll("-", "/")}.log`);
        if (text.trim()) {
          mkdirSync(dirname(path), { recursive: true });
          appendFileSync(path, `${date} ${time} ${text.trimEnd()}\n`);
        }
        failed = false;
      } catch (err) {
        // 로그를 못 써도 웹은 계속 돌아야 한다. 같은 오류를 줄마다 되풀이하지 않는다
        if (!failed) write(`로그 파일에 쓰지 못함: ${err}\n`);
        failed = true;
      }
      return write(chunk, ...rest);
    }) as typeof stream.write;
  }
}
