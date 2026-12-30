package com.twinfang.sejongcampus.notification.core;

import com.twinfang.sejongcampus.member.core.Interest;
import java.util.Arrays;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

/**
 * 켜고 끄는 알림 하나하나. 새 알림은 여기에 한 줄을 더하고 NotificationSender로 보낸다. 설정 화면은 서버가 준 목록을 그대로 그린다.
 * interest가 있으면 켜짐을 관심 분야로 저장한다. 이름은 DB와 앱에 남으므로 바꾸지 않는다
 */
@Getter
@RequiredArgsConstructor
public enum NotificationKind {
  SAVED_DEADLINE_3_DAYS(NotificationDomain.SAVED_NOTICE, "마감 3일 전", true),
  SAVED_DEADLINE_1_DAY(NotificationDomain.SAVED_NOTICE, "마감 하루 전", true),
  SAVED_DEADLINE_CHANGED(NotificationDomain.SAVED_NOTICE, "마감일이 바뀌었을 때", true),
  NOTICE_ACADEMIC(NotificationDomain.NEW_NOTICE, Interest.ACADEMIC),
  NOTICE_SCHOLARSHIP(NotificationDomain.NEW_NOTICE, Interest.SCHOLARSHIP),
  NOTICE_EXTRACURRICULAR(NotificationDomain.NEW_NOTICE, Interest.EXTRACURRICULAR),
  NOTICE_EXCHANGE(NotificationDomain.NEW_NOTICE, Interest.EXCHANGE),
  NOTICE_INTERNSHIP(NotificationDomain.NEW_NOTICE, Interest.INTERNSHIP),
  NOTICE_RESEARCH(NotificationDomain.NEW_NOTICE, Interest.RESEARCH),
  NOTICE_CLUB(NotificationDomain.NEW_NOTICE, Interest.CLUB),
  NOTICE_STARTUP(NotificationDomain.NEW_NOTICE, Interest.STARTUP),
  NOTICE_EDUCATION(NotificationDomain.NEW_NOTICE, Interest.EDUCATION),
  NOTICE_GENERAL(NotificationDomain.NEW_NOTICE, Interest.GENERAL),
  KEYWORD(NotificationDomain.NEW_NOTICE, "내 키워드", true),
  ELIGIBLE_ONLY(NotificationDomain.NEW_NOTICE, "내 조건에 맞는 것만", false),
  NOTICE_CONTEST(NotificationDomain.CONTEST, Interest.CONTEST),
  EXTERNAL_CONTEST(NotificationDomain.CONTEST, "학교 밖 공모전 추천", false),
  NOTICE_ACTIVITY(NotificationDomain.ACTIVITY, Interest.ACTIVITY),
  EXTERNAL_ACTIVITY(NotificationDomain.ACTIVITY, "학교 밖 대외활동 추천", false),
  COURSE_REGISTRATION(NotificationDomain.ACADEMIC, "수강신청", true),
  TUITION(NotificationDomain.ACADEMIC, "등록금", true),
  LEAVE_AND_RETURN(NotificationDomain.ACADEMIC, "휴학·복학", true),
  GRADE(NotificationDomain.ACADEMIC, "성적 열람", true),
  CLASS_START(NotificationDomain.ACADEMIC, "수업 시작 10분 전", true),
  CLASSROOM_PERMIT(NotificationDomain.ACADEMIC, "예약한 강의실의 사용허가서", true),
  UPCOMING_NOTICE(NotificationDomain.ACADEMIC, "곧 올라올 학사 공지", true),
  COURSE_NOTICE(NotificationDomain.COURSE, "새 공지", true),
  COURSE_MATERIAL(NotificationDomain.COURSE, "새 자료", true),
  COURSE_ASSIGNMENT(NotificationDomain.COURSE, "과제 마감", true),
  COURSE_VIDEO(NotificationDomain.COURSE, "영상 마감", true),
  COMMUNITY_COMMENT(NotificationDomain.COMMUNITY, "내 글의 댓글", true),
  COMMUNITY_REPLY(NotificationDomain.COMMUNITY, "내 댓글의 답글", true),
  FEED_LIKE(NotificationDomain.COMMUNITY, "내 사진의 좋아요", true),
  FEED_COMMENT(NotificationDomain.COMMUNITY, "내 사진의 댓글", true),
  FEED_REPLY(NotificationDomain.COMMUNITY, "사진에 쓴 내 댓글의 답글", true),
  STORY_MENTION(NotificationDomain.COMMUNITY, "스토리에서 나를 언급했을 때", true),
  STORY_ANSWER(NotificationDomain.COMMUNITY, "내 스토리의 설문과 질문에 온 답", true),
  OFFICIAL_POST(NotificationDomain.COMMUNITY, "알림을 켠 공식 계정의 새 글", true),
  OFFICIAL_ACCOUNT(NotificationDomain.COMMUNITY, "내가 맡은 공식 계정의 소식", true),
  GATHER_UPDATE(NotificationDomain.COMMUNITY, "같이 하기의 지원, 참여, 선택 소식", true),
  GATHER_SOON(NotificationDomain.COMMUNITY, "같이 하기로 만나기 30분 전", true),
  MARKET_UPDATE(NotificationDomain.MARKET, "지원, 선택, 모집 완료 소식", true),
  CHAT_MESSAGE(NotificationDomain.CHAT, "새 메시지", true),
  TEAM_INVITED(NotificationDomain.CHAT, "팀 채팅방에 초대받았을 때", true),
  CLUB_RECRUIT_START(NotificationDomain.CLUB, "저장한 동아리의 모집 시작", true),
  CLUB_RECRUIT_3_DAYS(NotificationDomain.CLUB, "저장한 동아리의 마감 3일 전", true),
  CLUB_RECRUIT_TODAY(NotificationDomain.CLUB, "저장한 동아리의 마감 당일", true),
  CLUB_RECRUIT_RESULT(NotificationDomain.CLUB, "지원 결과", true),
  CLUB_INTERVIEW(NotificationDomain.CLUB, "면접 시간 안내", true),
  CLUB_RECRUIT_APPLIED(NotificationDomain.CLUB, "새 지원서", true),
  CLUB_MEMBER(NotificationDomain.CLUB, "동아리 부원이 됐을 때", true),
  CLUB_JOIN_REQUESTED(NotificationDomain.CLUB, "새 가입 신청", true),
  CLUB_JOIN_RESULT(NotificationDomain.CLUB, "가입 신청 결과", true),
  CLUB_MANAGER(NotificationDomain.CLUB, "운영진이 됐을 때", true),
  CLUB_NOTICE(NotificationDomain.CLUB, "동아리 공지", true),
  CLUB_EVENT(NotificationDomain.CLUB, "행사 소식", true),
  CLUB_POLL(NotificationDomain.CLUB, "투표 소식", true),
  CLUB_ROSTER(NotificationDomain.CLUB, "동아리 명부 확인", true),
  CLUB_GUIDE(NotificationDomain.CLUB, "세종캠퍼스가 보내는 운영 안내", true),
  CLUB_APPLICATION(NotificationDomain.CLUB, "운영진 신청 결과", true),
  FRIEND_REQUEST(NotificationDomain.FRIEND, "친구 요청을 받았을 때", true),
  FRIEND_ADDED(NotificationDomain.FRIEND, "친구가 됐을 때", true),
  INVITE_JOINED(NotificationDomain.FRIEND, "초대한 친구가 가입했을 때", true),
  TODO_CHEER(NotificationDomain.FRIEND, "할 일을 응원받았을 때", true),
  MEET_INVITED(NotificationDomain.MEET, "약속에 초대받았을 때", true),
  MEET_CONFIRMED(NotificationDomain.MEET, "약속 시간을 정했을 때", true),
  EVENT_OPEN(NotificationDomain.EVENT, "신청이 열리기 10분 전", true),
  EVENT_RESULT(NotificationDomain.EVENT, "당첨됐을 때", true),
  EVENT_SEAT(NotificationDomain.EVENT, "자리가 났을 때", true),
  EVENT_CANCELED(NotificationDomain.EVENT, "행사가 취소됐을 때", true),
  PROMOTION_OPEN(NotificationDomain.EVENT, "세종캠퍼스 이벤트가 열리기 10분 전", true),
  PROMOTION_RESULT(NotificationDomain.EVENT, "세종캠퍼스 이벤트의 결과와 경품 소식", true),
  STUDY_TIMER(NotificationDomain.STUDY, "타이머가 끝나기 10분 전과 멈췄을 때", true),
  SHOWCASE_APPLICATION(NotificationDomain.APPLICATION, "학생 서비스 신청 결과", true),
  STUDENT_NEWS_APPLICATION(NotificationDomain.APPLICATION, "학생 소식 신청 결과", true),
  EMOTICON_APPLICATION(NotificationDomain.APPLICATION, "이모티콘 신청 결과", true),
  EXAM_REFUND(NotificationDomain.APPLICATION, "족보 환불 소식", true),
  SHOP_REQUEST(NotificationDomain.APPLICATION, "학교 주변 맛집 등록 결과", true),
  SERVICE(NotificationDomain.SERVICE, "점검과 장애 안내", true);

  private final NotificationDomain domain;
  private final String label;
  private final boolean defaultEnabled;
  private final Interest interest;

  NotificationKind(NotificationDomain domain, String label, boolean defaultEnabled) {
    this(domain, label, defaultEnabled, null);
  }

  NotificationKind(NotificationDomain domain, Interest interest) {
    this(domain, interest.getLabel(), false, interest);
  }

  public static NotificationKind of(Interest interest) {
    return Arrays.stream(values()).filter(kind -> kind.interest == interest).findFirst().orElseThrow();
  }
}
