const URLS = /https?:\/\/[^\s<>"“”‘’]+/gi;
// 주소에 바로 붙여 쓴 조사. 앞이 한글이면 한글이 든 주소의 일부일 수 있어 그대로 둔다
const PARTICLE = /(?<=[\w)\]}]|^https?:\/\/[^/]+\/)(?:(?:에서|으로|에게|까지|부터|에|로)(?:는|도|만)?|이에요|예요|입니다|이랑|하고|이나|은|는|이|가|을|를|과|와|도|만|의|랑|나)$/i;
// "a.com참고"처럼 도메인 끝에 붙은 한글
const AFTER_HOST = /^(https?:\/\/[^\s/?#]*\.[a-z]{2,}(?::\d+)?)[가-힣][^/?#]*$/i;
const PAIRS: Record<string, string> = { ")": "(", "]": "[", "}": "{" };
const count = (text: string, char: string) => text.split(char).length - 1;

/** 글에서 찾은 주소의 끝에 붙은 문장 부호, 짝이 없는 닫는 괄호, 조사를 뺀다 */
function trimUrl(found: string): string {
  let url = found.replace(AFTER_HOST, "$1");
  for (let before = ""; before !== url;) {
    before = url;
    url = url.replace(/[.,!?;:'…·~]+$/, "").replace(PARTICLE, "");
    const last = url.slice(-1), open = PAIRS[last];
    if (open && count(url, last) > count(url, open)) url = url.slice(0, -1);
  }
  return url;
}

/** 글을 주소와 나머지로 나눈다. 홀수 번째가 주소다 */
export function splitUrls(text: string): string[] {
  const parts: string[] = [];
  let from = 0;
  for (const { 0: found, index } of text.matchAll(URLS)) {
    const url = trimUrl(found);
    if (!URL.canParse(url)) continue;
    parts.push(text.slice(from, index), url);
    from = index + url.length;
  }
  return [...parts, text.slice(from)];
}
