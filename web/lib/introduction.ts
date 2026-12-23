import type { Introduction } from "./api";

export type LinkKey = "github" | "instagram" | "linkedin" | "website";
type LinkField = { key: LinkKey; label: string; placeholder: string; error: string };
export const LINK_FIELDS: LinkField[] = [
  { key: "github", label: "GitHub", placeholder: "아이디나 주소", error: "GitHub 아이디나 프로필 주소를 적어 주세요." },
  { key: "instagram", label: "Instagram", placeholder: "아이디나 주소", error: "Instagram 아이디나 프로필 주소를 적어 주세요." },
  { key: "linkedin", label: "LinkedIn", placeholder: "linkedin.com/in/ 뒤의 이름이나 주소", error: "LinkedIn 프로필 주소를 적어 주세요." },
  { key: "website", label: "웹사이트", placeholder: "https://", error: "https로 시작하는 웹사이트 주소를 적어 주세요." },
];

export const EMPTY_INTRODUCTION: Introduction = { headline: "", about: "", github: null, instagram: null, linkedin: null, website: null, published: false };

// 서버가 받는 주소 모양(server의 Introduction)과 같아야 한다
const SITES = {
  github: { base: "https://github.com/", address: /^(?:https?:\/\/)?(?:www\.)?github\.com\/([^/?#]+)/i, id: /^[A-Za-z0-9-]{1,39}$/ },
  instagram: { base: "https://www.instagram.com/", address: /^(?:https?:\/\/)?(?:www\.)?instagram\.com\/([^/?#]+)/i, id: /^[A-Za-z0-9._]{1,30}$/ },
  linkedin: { base: "https://www.linkedin.com/in/", address: /^(?:https?:\/\/)?(?:[a-z]+\.)?linkedin\.com\/in\/([^/?#]+)/i, id: /^[^\s/?#:@.]{1,200}$/ },
};

function toWebsite(text: string): string | undefined {
  try {
    const url = new URL(/^[a-z]+:\/\//i.test(text) ? text : `https://${text}`);
    const ok = url.protocol === "https:" && url.hostname.includes(".") && !url.username && url.href.length <= 300;
    return ok ? url.href : undefined;
  } catch {
    return undefined;
  }
}

/** 아이디나 주소를 저장할 주소로 바꾼다. 비었으면 null, 알아볼 수 없으면 undefined */
export function toLink(key: LinkKey, input: string): string | null | undefined {
  const text = input.trim();
  if (!text) return null;
  if (key === "website") return toWebsite(text);
  const { base, address, id } = SITES[key];
  const found = address.exec(text)?.[1] ?? text.replace(/^@/, "");
  return id.test(found) ? base + found : undefined;
}
