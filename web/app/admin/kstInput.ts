const KST = 9 * 60 * 60 * 1000;
// 입력 칸의 시각은 한국 시간이다
export const toInput = (iso: string) => (iso ? new Date(Date.parse(iso) + KST).toISOString().slice(0, 16) : "");
export const toIso = (value: string) => new Date(`${value}:00+09:00`).toISOString();
export const when = (iso: string) => new Intl.DateTimeFormat("ko-KR", { timeZone: "Asia/Seoul", month: "long", day: "numeric", hour: "2-digit", minute: "2-digit" }).format(new Date(iso));
