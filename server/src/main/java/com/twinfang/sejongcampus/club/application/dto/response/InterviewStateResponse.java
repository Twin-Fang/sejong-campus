package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.infrastructure.entity.ClubRecruitApplication;
import java.time.Instant;
import java.util.List;

/**
 * 지원자 한 명의 면접. available은 답하기 전이면 null, 맞는 시간이 없으면 빈 목록이다. at은 정한 시간이고 지원자에게는 알린 뒤에만 준다.
 * changeReason이 있으면 시간을 바꿔 달라고 한 것이고, changeKept면 운영진이 그대로 두기로 했다
 */
public record InterviewStateResponse(List<Instant> available, String note, Instant at, boolean sent, String changeReason, boolean changeKept) {

  public static InterviewStateResponse of(ClubRecruitApplication application, boolean applicant) {
    boolean sent = application.getInterviewSentAt() != null;
    return new InterviewStateResponse(application.getAvailableSlots(), application.getAvailabilityNote(),
        applicant && !sent ? null : application.getInterviewAt(), sent, application.getChangeReason(), application.getChangeKeptAt() != null);
  }
}
