/* eslint-disable @next/next/no-img-element -- 로그인한 참여자만 받는 사진이라 Next 이미지 서버를 거치지 않는다 */
import { Icon } from "@/components/Icon";
import { chatFileUrl, type ChatMessage } from "@/lib/api";
import { sizeLabel } from "@/lib/attachments";
import s from "./chat.module.css";

/** 메시지로 보낸 사진. 누르면 크게 열린다 */
export const Photos = ({ message }: { message: ChatMessage }) => message.files.length ? (
  <div className={s.photos} data-count={message.files.length}>{message.files.map((it, i) => <a key={it.id} href={chatFileUrl(message, it.id)} target="_blank" rel="noopener noreferrer"><img src={chatFileUrl(message, it.id)} alt={`보낸 사진 ${i + 1}`} /></a>)}</div>
) : null;

/** 메시지로 보낸 문서 */
export const Documents = ({ message }: { message: ChatMessage }) => message.documents.length ? (
  <ul className={s.documents}>{message.documents.map((it) => <li key={it.id}><a href={chatFileUrl(message, it.id)}><Icon name="paper" /><span><strong>{it.originalName}</strong><small>{sizeLabel(it.sizeBytes)} · 눌러서 받기</small></span></a></li>)}</ul>
) : null;
