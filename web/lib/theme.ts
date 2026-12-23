const KEY = "cg_theme";

export function isDark(): boolean {
  return document.documentElement.dataset.seedColorMode === "dark-only";
}

export function setDark(dark: boolean): void {
  document.documentElement.dataset.seedColorMode = dark ? "dark-only" : "light-only";
  try {
    localStorage.setItem(KEY, dark ? "dark" : "light");
  } catch {
    // 저장이 막힌 브라우저에서는 이번 화면에서만 바뀐다
  }
}

export function onThemeChange(callback: () => void): () => void {
  const observer = new MutationObserver(callback);
  observer.observe(document.documentElement, { attributes: true, attributeFilter: ["data-seed-color-mode"] });
  return () => observer.disconnect();
}
