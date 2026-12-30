package com.twinfang.sejongcampus.admin.application.dto.response;

import com.twinfang.sejongcampus.admin.core.AdminArea;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;

/** 관리자가 처리할 일의 건수. 각 화면의 처리 전 목록에 있는 수와 같다 */
public record PendingResponse(long inquiries, long communityReports, long chatReports, long feedReports, long answerReports, long courseReviewReports,
    long examReports, long profileReports, long noticeReviews, long clubApplications, long clubLeaderMessages, long showcaseApplications, long emoticonApplications, long eventsWithoutBuilding, long gatherReports,
    long officialReports, long studentNewsApplications, long studentNewsReports, long gameReports, long shopReports, long supportReplies, long quizReports, long examRefunds) {

  /** 권한이 없는 영역의 건수는 0으로 바꾼다 */
  public PendingResponse visibleTo(CurrentAdmin admin) {
    return new PendingResponse(
        count(admin, AdminArea.INQUIRY, inquiries),
        count(admin, AdminArea.REPORT, communityReports),
        count(admin, AdminArea.REPORT, chatReports),
        count(admin, AdminArea.REPORT, feedReports),
        count(admin, AdminArea.REPORT, answerReports),
        count(admin, AdminArea.REPORT, courseReviewReports),
        count(admin, AdminArea.REPORT, examReports),
        count(admin, AdminArea.REPORT, profileReports),
        count(admin, AdminArea.REPORT, noticeReviews),
        count(admin, AdminArea.CLUB, clubApplications),
        count(admin, AdminArea.CLUB, clubLeaderMessages),
        count(admin, AdminArea.REPORT, showcaseApplications),
        count(admin, AdminArea.REPORT, emoticonApplications),
        count(admin, AdminArea.CLUB, eventsWithoutBuilding),
        count(admin, AdminArea.REPORT, gatherReports),
        count(admin, AdminArea.CLUB, officialReports),
        count(admin, AdminArea.REPORT, studentNewsApplications),
        count(admin, AdminArea.REPORT, studentNewsReports),
        count(admin, AdminArea.REPORT, gameReports),
        count(admin, AdminArea.REPORT, shopReports),
        count(admin, AdminArea.INQUIRY, supportReplies),
        count(admin, AdminArea.REPORT, quizReports),
        count(admin, AdminArea.CREDIT, examRefunds));
  }

  private static long count(CurrentAdmin admin, AdminArea area, long count) {
    return admin.has(area) ? count : 0;
  }
}
