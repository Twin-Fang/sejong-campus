package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.ClubApplicantState;
import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * 여는 동아리의 운영진이 보는 신청. 최근에 신청한 사람이 앞이고 참가비 기록만 남은 사람은 뒤다.
 * collected는 낸 참가비의 합이다. unanswered는 우리 동아리에서 답하지 않은 사람 수이고, remindedOn과 feeRemindedOn은 마지막으로 다시 알린 날이다
 */
public record ClubEventApplicationsResponse(UUID eventId, String name, boolean canceled, boolean answerOpen, ClubEventFormResponse form,
    long collected, int unanswered, LocalDate remindedOn, LocalDate feeRemindedOn, List<Applicant> applicants) {

  /** 탈퇴했으면 이름과 payment만 있다. submittedAt은 신청이 남아 있을 때만 있고, clubName은 지금 속한 동아리다 */
  public record Applicant(UUID id, ClubApplicantState state, String name, String studentId, String major, String grade, Avatar avatar, String photoUrl,
      String clubName, Instant submittedAt, List<RecruitAnswer> answers, ClubEventPaymentResponse payment) {
  }
}
