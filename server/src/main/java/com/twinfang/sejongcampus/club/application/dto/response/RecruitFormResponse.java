package com.twinfang.sejongcampus.club.application.dto.response;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import com.twinfang.sejongcampus.club.core.RecruitDecision;
import com.twinfang.sejongcampus.club.core.RecruitProcess;
import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import com.twinfang.sejongcampus.club.core.RecruitStatus;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.UUID;

/**
 * 지원하는 학생이 보는 지원서. applicant는 운영진에게 함께 보이는 내 정보다. joined는 이미 부원이거나 운영진인지다.
 * application은 아직 지원하지 않았으면 null이다
 */
public record RecruitFormResponse(UUID clubId, String clubName, UUID postId, String title, LocalDate startsOn,
    @JsonFormat(pattern = "HH:mm") LocalTime startsTime, LocalDate endsOn, @JsonFormat(pattern = "HH:mm") LocalTime endsTime,
    RecruitStatus recruitStatus, List<RecruitQuestion> questions, Applicant applicant, boolean joined, boolean canApply, MyApplication application,
    RecruitProcess process) {

  public record Applicant(String studentId, String name, String major, String grade) {
  }

  /** result는 최종 결과를 보내기 전에는 늘 null이다. message는 결과와 함께 받은 말이고, schedule은 면접할 차례이고 시간이 열렸을 때만 있다 */
  public record MyApplication(UUID id, List<RecruitAnswer> answers, Instant submittedAt, RecruitDecision result, Instant resultSentAt,
      boolean canEdit, boolean canCancel,
      boolean documentPassed, boolean withdrawn, boolean canWithdraw, String message, InterviewStateResponse interview, RecruitInterviewResponse schedule) {
  }
}
