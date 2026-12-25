import type { Attachment } from "@/lib/api";
import s from "./inquiry.module.css";

/** 문의에 붙인 사진. 누르면 원래 크기로 열린다 */
export function InquiryPhotos({ images, urlOf }: { images: Attachment[]; urlOf: (fileId: string) => string }) {
  if (!images.length) return null;
  return (
    <div className={s.photos}>
      {/* 로그인 쿠키로 받는 사진이라 next/image를 쓸 수 없다 */}
      {/* eslint-disable-next-line @next/next/no-img-element */}
      {images.map((f) => <a key={f.id} href={urlOf(f.id)} target="_blank" rel="noopener noreferrer" aria-label={`${f.originalName} 크게 보기`}><img src={urlOf(f.id)} alt={f.originalName} width={88} height={88} loading="lazy" /></a>)}
    </div>
  );
}
