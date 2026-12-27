import s from "./post.module.css";

/** 글과 댓글을 쓴 사람의 자리에 놓는 기본 얼굴. 서버가 누구인지 주지 않아 모두 같다. */
export const WriterFace = ({ size }: { size: number }) => (
  <svg className={s.face} width={size} height={size} viewBox="0 0 24 24" aria-hidden="true"><path d="M12 6.5a4 4 0 1 0 0 8a4 4 0 1 0 0-8ZM4 25a8 8 0 0 1 16 0Z" /></svg>
);
