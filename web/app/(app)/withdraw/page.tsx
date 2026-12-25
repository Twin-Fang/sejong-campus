import type { Metadata } from "next";
import Link from "next/link";
import { CONTACT_URL } from "@/lib/contact";
import s from "../legal.module.css";

export const metadata: Metadata = { title: "탈퇴 안내 | 세종캠퍼스" };

/** 스토어에 등록하는 탈퇴 주소. 앱을 지운 학생도 웹에서 탈퇴할 수 있다. */
export default function WithdrawPage() {
  return (
    <article className={s.doc}>
      <h1>탈퇴 안내</h1>
      <p>앱을 지웠어도 웹에서 세종캠퍼스를 탈퇴할 수 있어요.</p>

      <h2>탈퇴하는 방법</h2>
      <ol>
        <li>학교 포털 계정으로 로그인해요.</li>
        <li><Link href="/me#account">내 정보의 계정</Link>에서 탈퇴하기를 눌러요.</li>
        <li>확인 창에서 탈퇴하기를 한 번 더 눌러요.</li>
      </ol>

      <h2>바로 지우는 정보</h2>
      <ul>
        <li>학번, 이름, 학과, 학년, 재학 상태</li>
        <li>성적, 시간표, 졸업 요건, 역량 점수</li>
        <li>관심 분야, 하고 싶은 일, 평점, 어학 점수, 프로필 캐릭터와 소개</li>
        <li>질문과 답변, 저장하거나 본 공지, 남은 크레딧과 내역</li>
        <li>커뮤니티 글과 좋아요, 댓글 내용, 강의평</li>
        <li>보낸 문의와 오류 제보, 붙인 사진, 답변</li>
        <li>알림용 기기 토큰, 알림 설정, 받은 알림</li>
      </ul>
      <p>지운 정보는 되돌릴 수 없어요.</p>

      <h2>남는 정보</h2>
      <ul>
        <li>크레딧을 두 번 받지 않게 하는 기록은 학번을 알아볼 수 없게 바꿔 남겨요.</li>
        <li>이용을 정지한 기록과 운영하면서 남긴 처리 기록은 학번과 함께 남아요.</li>
        <li>커뮤니티 댓글은 내용을 지우고 자리만 남겨요.</li>
        <li>올린 족보는 이미 산 학생이 받을 수 있게 누가 올렸는지 지우고 남겨요.</li>
      </ul>

      <h2>로그인할 수 없다면</h2>
      <p><a href={CONTACT_URL} target="_blank" rel="noopener">지원 페이지</a>에서 탈퇴하고 싶다고 문의해 주세요.</p>
      <p>모으는 정보와 쓰는 곳은 <Link href="/privacy">개인정보처리방침</Link>에 있어요.</p>
    </article>
  );
}
