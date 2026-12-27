// 받아 둔 목록을 화면에서 거를 때 쓰는 규칙. 서버의 SearchText.java, 앱의 core/search_text.dart와 결과가 같아야 한다
const ROMAN: Record<string, string> = { "Ⅰ": "1", "Ⅱ": "2", "Ⅲ": "3", "Ⅳ": "4", "ⅰ": "1", "ⅱ": "2", "ⅲ": "3", "ⅳ": "4" };
// |는 이름과 연구분야처럼 다른 값을 이어 붙인 자리다
const OTHERS = /[^a-z0-9+#|\u00c0-\u04ff\u1100-\u11ff\u3040-\u30ff\u4e00-\u9fff\uac00-\ud7a3]+/g;

const unifySigns = (value: string) => value.replace(/[Ⅰ-Ⅳⅰ-ⅳ]/g, (sign) => ROMAN[sign]).normalize("NFKC").toLowerCase()
  .replace(/(?<![a-z])iii(?![a-z])/g, "3").replace(/(?<![a-z])ii(?![a-z])/g, "2").replace(/(?<![a-z])iv(?![a-z])/g, "4")
  // I는 영어 문장과 i5 같은 이름에도 있어 다른 말 바로 뒤에 혼자 있을 때만 숫자로 본다
  .replace(/([가-힣][\s(-]*|[a-z]{2}\s+)i(?![a-z0-9'’-]|[/&][a-z])/g, (_, before: string) => `${before}1`)
  // C++와 C#을 C와 가리려고 영어 뒤의 +와 #은 남긴다
  .replace(/(?<![a-z]|[a-z]\+)[+#]/g, " ");
// 숫자 사이에는 빈칸을 하나 남겨 "아이폰 7 128GB"의 7과 128이 한 숫자가 되지 않게 한다
const removeOthers = (text: string) => text.replace(OTHERS, " ").replace(/(?<![0-9]) | (?![0-9])/g, "");
export const normalizeSearchText = (value: string) => removeOthers(unifySigns(value));

function toPattern(word: string): string {
  if (word === "i") return `i|${toPattern("1")}`;
  // "프로그래밍 2"의 2가 연도에 든 2와 맞지 않게 한다
  if (/^[0-9]$/.test(word)) return `(?<![0-9])${word}(?![0-9])`;
  const escaped = word.replaceAll("+", "\\+");
  return /^(.*[^a-z])?[a-z]$/.test(word) ? `${escaped}(?![+#])` : escaped;
}

/** 검색어의 낱말이 값들 안에 모두 들어 있는지 보는 함수를 준다. 검색어가 비면 모두 맞고, 기호뿐이면 아무것도 맞지 않는다. */
export function searchMatcher(query: string): (...values: string[]) => boolean {
  if (!query.trim()) return () => true;
  const patterns = unifySigns(query).replaceAll("|", " ").split(/\s+/).map(removeOthers).filter(Boolean).map((word) => new RegExp(toPattern(word)));
  return (...values) => {
    const text = normalizeSearchText(values.join("|"));
    return patterns.length > 0 && patterns.every((pattern) => pattern.test(text));
  };
}
