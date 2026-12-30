package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.RecruitDecision;
import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubRecruitApplication;
import com.twinfang.sejongcampus.member.core.Avatar;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 운영진이 보는 지원서. 지원자에게 주지 않는다. answers는 하나를 열 때만 있고 질문 순서다 */
public record RecruitApplicationResponse(UUID id, String studentId, String name, String major, String grade, Avatar avatar, String photoUrl, Instant submittedAt,
    RecruitDecision decision, String memo, Instant resultSentAt, List<Answered> answers,
    boolean documentPassed, boolean withdrawn, InterviewStateResponse interview) {

  /** 답하지 않았으면 values가 비어 있다 */
  public record Answered(RecruitQuestion question, List<String> values) {
  }

  public static RecruitApplicationResponse of(ClubRecruitApplication application, Member member, List<Answered> answers) {
    return new RecruitApplicationResponse(application.getId(), member.getStudentId(), member.getName(), member.getMajor(), member.getGrade(),
        member.getAvatar(), member.getPhotoUrl(), application.getSubmittedAt(), application.getDecision(), application.getMemo(), application.getResultSentAt(), answers,
        application.getDocumentPassedAt() != null, application.getWithdrawnAt() != null, InterviewStateResponse.of(application, false));
  }
}
