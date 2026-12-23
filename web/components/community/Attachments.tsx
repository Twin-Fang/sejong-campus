import { Icon } from "@/components/Icon";
import type { Attachment } from "@/lib/api";
import { isImage, sizeLabel } from "@/lib/attachments";
import s from "./community.module.css";

/** 글에 붙은 사진과 파일. 사진은 크게 보이고 누르면 원래 크기로 열린다. */
export function Attachments({ files, urlOf }: { files: Attachment[]; urlOf: (fileId: string) => string }) {
  if (!files.length) return null;
  const images = files.filter(isImage), documents = files.filter((f) => !isImage(f));
  return (
    <div className={s.attachments}>
      {/* eslint-disable-next-line @next/next/no-img-element */}
      {images.map((f) => <a key={f.id} href={urlOf(f.id)} target="_blank" rel="noopener noreferrer" aria-label={`${f.originalName} 크게 보기`}><img src={urlOf(f.id)} alt={f.originalName} loading="lazy" /></a>)}
      {documents.length ? <ul>{documents.map((f) => <li key={f.id}><a href={urlOf(f.id)}><Icon name="clip" size={22} /><span>{f.originalName}</span><small>{sizeLabel(f.sizeBytes)}</small></a></li>)}</ul> : null}
    </div>
  );
}
