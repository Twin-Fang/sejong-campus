package com.twinfang.sejongcampus.admin.application.dto.response;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;

/** 관리자가 처리할 일의 건수. 각 화면의 처리 전 목록에 있는 수와 같다 */
public record PendingResponse(long inquiries, long communityReports, long chatReports, long feedReports, long answerReports, long courseReviewReports,
    long examReports, long profileReports, long noticeReviews, long clubApplications, long clubLeaderMessages, long showcaseApplications, long emoticonApplications, long eventsWithoutBuilding, long gatherReports,
    long officialReports, long studentNewsApplications, long studentNewsReports, long gameReports, long shopReports, long supportReplies, long quizReports, long examRefunds) {

  /** 권한이 없는 일의 건수는 0으로 바꾼다 */
  public PendingResponse visibleTo(CurrentAdmin admin) {
    return new PendingResponse(
        count(admin, AdminPermission.INQUIRY, inquiries),
        count(admin, AdminPermission.COMMUNITY_REPORT, communityReports),
        count(admin, AdminPermission.CHAT_REPORT, chatReports),
        count(admin, AdminPermission.FEED_REPORT, feedReports),
        count(admin, AdminPermission.ANSWER_REPORT, answerReports),
        count(admin, AdminPermission.COURSE_REVIEW, courseReviewReports),
        count(admin, AdminPermission.EXAM_REPORT, examReports),
        count(admin, AdminPermission.PROFILE_REPORT, profileReports),
        count(admin, AdminPermission.NOTICE_REVIEW, noticeReviews),
        count(admin, AdminPermission.CLUB, clubApplications),
        count(admin, AdminPermission.CLUB_LEADER, clubLeaderMessages),
        count(admin, AdminPermission.SHOWCASE, showcaseApplications),
        count(admin, AdminPermission.EMOTICON, emoticonApplications),
        count(admin, AdminPermission.CAMPUS, eventsWithoutBuilding),
        count(admin, AdminPermission.GATHER, gatherReports),
        count(admin, AdminPermission.OFFICIAL, officialReports),
        count(admin, AdminPermission.STUDENT_NEWS, studentNewsApplications),
        count(admin, AdminPermission.STUDENT_NEWS_REPORT, studentNewsReports),
        count(admin, AdminPermission.GAME, gameReports),
        count(admin, AdminPermission.SHOP, shopReports),
        count(admin, AdminPermission.SUPPORT, supportReplies),
        count(admin, AdminPermission.QUIZ, quizReports),
        count(admin, AdminPermission.EXAM_REFUND, examRefunds));
  }

  private static long count(CurrentAdmin admin, AdminPermission permission, long count) {
    return admin.has(permission) ? count : 0;
  }
}
