package com.twinfang.sejongcampus.admin.core;

import java.util.Arrays;
import java.util.Collection;
import java.util.EnumSet;
import java.util.Set;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 관리자마다 켜고 끄는 권한. 이름이 DB에 저장되므로 바꾸지 않는다 */
@Getter
@RequiredArgsConstructor
public enum AdminPermission {
  // 처리할 일
  INQUIRY("문의"),
  SUPPORT("학생 메시지"),
  COMMUNITY_REPORT("커뮤니티 신고"),
  CHAT_REPORT("채팅 신고"),
  FEED_REPORT("피드 신고"),
  ANSWER_REPORT("AI 답변 신고"),
  STUDENT_NEWS_REPORT("학생 소식 신고"),
  COURSE_REVIEW("강의평 신고"),
  EXAM_REPORT("족보 신고"),
  EXAM_REFUND("족보 환불"),
  PROFILE_REPORT("프로필 신고"),
  NOTICE_REVIEW("의심 공지"),
  STUDENT_NEWS("학생 소식"),
  // 회원
  MEMBER_VIEW("회원 보기"),
  MEMBER_GRADE("성적과 역량 보기"),
  MEMBER_SUSPEND("정지하기"),
  MEMBER_PHOTO("프로필 사진 지우기"),
  MEMBER_PUSH("시험 알림 보내기"),
  MEMBER_WITHDRAW("탈퇴시키기"),
  MEMBER_ACTIVITY("활동 보기"),
  QUESTION_VIEW("AI 질문 보기"),
  ACTION_LOG("관리 기록"),
  LOGIN_UNLOCK("로그인 제한 풀기"),
  // 서비스
  BOARD("커뮤니티 게시판"),
  OFFICIAL("공식 계정"),
  GATHER("같이 하기"),
  SHOP("학교 주변"),
  GAME("미니게임"),
  QUIZ("퀴즈"),
  STUDY("공부 타이머"),
  MCP("AI 연결"),
  MARKET("장터"),
  CHAT_VIEW("채팅 보기"),
  EMOTICON("이모티콘"),
  CLUB("동아리 정보와 신청"),
  CLUB_RUN("동아리 운영"),
  CLUB_LEADER("동아리 회장단"),
  SHOWCASE("세종 앱 모음"),
  EVENT("행사 신청"),
  CAMPUS("지도 행사"),
  CURRICULUM("수강편람"),
  COURSE_ALIAS("과목 별칭"),
  // 운영
  USAGE("이용 현황"),
  SERVICE_MESSAGE("서비스 공지"),
  POPUP_NOTICE("팝업 공지"),
  PROMOTION("이벤트"),
  MISSION("크레딧 미션"),
  BANNER("배너"),
  ALERT_CONTACT("관리자 알림"),
  ANSWER_FEEDBACK("답변 평가"),
  CREDIT_VIEW("크레딧 보기"),
  CREDIT_ADJUST("크레딧 주고 회수하기"),
  INVITE("친구 초대"),
  PAYMENT_VIEW("결제 보기"),
  PAYMENT_REFUND("결제 환불하기"),
  LOG("로그"),
  APP_MAINTENANCE("앱 점검"),
  APP_VERSION("앱 최소 버전"),
  DAILY_ANSWERS("하루 답변 수");

  private final String label;

  /** 배포하는 동안 다른 버전의 서버가 저장한 모르는 권한은 뺀다 */
  public static Set<AdminPermission> parse(Collection<String> names) {
    Set<AdminPermission> permissions = EnumSet.noneOf(AdminPermission.class);
    Arrays.stream(values()).filter(permission -> names.contains(permission.name())).forEach(permissions::add);
    return permissions;
  }
}
