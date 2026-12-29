package com.twinfang.sejongcampus.appadmin.application.dto.response;

import com.twinfang.sejongcampus.admin.application.dto.response.PendingResponse;

/** 앱에서 처리할 수 있는 일의 건수. 의심 공지와 건물이 없는 행사는 웹에서만 처리해 뺀다 */
public record AppPendingResponse(long inquiries, long communityReports, long chatReports, long feedReports, long courseReviewReports,
    long examReports, long profileReports, long answerReports, long clubApplications, long showcaseApplications,
    long studentNewsApplications, long supportReplies, long quizReports) {

  public static AppPendingResponse of(PendingResponse pending) {
    return new AppPendingResponse(pending.inquiries(), pending.communityReports(), pending.chatReports(), pending.feedReports(),
        pending.courseReviewReports(), pending.examReports(), pending.profileReports(), pending.answerReports(),
        pending.clubApplications(), pending.showcaseApplications(), pending.studentNewsApplications(), pending.supportReplies(),
        pending.quizReports());
  }
}
