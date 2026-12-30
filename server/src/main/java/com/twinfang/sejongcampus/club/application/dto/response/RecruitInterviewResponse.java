package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.InterviewWindow;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubRecruitInterview;
import java.time.Instant;
import java.util.List;

/** 면접을 여는 날과 시간. slots는 하나하나의 시작 시간이다 */
public record RecruitInterviewResponse(List<InterviewWindow> windows, int minutes, int capacity, String place, Instant answerUntil,
    boolean answerOpen, List<Instant> slots) {

  public static RecruitInterviewResponse from(ClubRecruitInterview interview) {
    return new RecruitInterviewResponse(interview.getWindows(), interview.getMinutes(), interview.getCapacity(), interview.getPlace(),
        interview.getAnswerUntil(), interview.isAnswerOpen(), interview.getSlots());
  }
}
