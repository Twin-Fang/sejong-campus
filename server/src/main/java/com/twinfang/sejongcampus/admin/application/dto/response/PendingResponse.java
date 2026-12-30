package com.twinfang.sejongcampus.admin.application.dto.response;

/** 관리자가 처리할 일의 건수. 각 화면의 처리 전 목록에 있는 수와 같다 */
public record PendingResponse(long inquiries, long communityReports, long chatReports, long feedReports, long answerReports, long courseReviewReports,
    long examReports, long profileReports, long noticeReviews, long clubApplications, long clubLeaderMessages, long showcaseApplications, long emoticonApplications, long eventsWithoutBuilding, long gatherReports,
    long officialReports, long studentNewsApplications, long studentNewsReports, long gameReports, long shopReports, long supportReplies, long quizReports, long examRefunds) {
}
