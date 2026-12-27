package com.twinfang.sejongcampus.studentnews.application.dto.response;

import com.twinfang.sejongcampus.community.application.dto.response.Reporter;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsReportReason;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 관리자가 보는 소식 하나. applicant는 마지막으로 신청한 학생이고 탈퇴했거나 관리자가 만들었으면 null이다.
 * hostOpen이 거짓이면 올린 동아리나 단체의 계정이 멈췄거나 지워져 올라간 소식도 보이지 않는다.
 * purgeAt은 지운 소식을 완전히 지우는 때다. actions와 reports는 하나를 볼 때만 채운다
 */
public record AdminStudentNewsResponse(MyStudentNewsResponse detail, Applicant applicant, boolean hostOpen, long version, Instant appliedAt, Instant deletedAt,
    String deleteReason, Instant purgeAt, int openReports, List<Action> actions, List<Report> reports) {

  public record Applicant(UUID memberId, String studentId, String name) {

  }

  public record Action(String type, String adminName, String detail, Instant createdAt) {

  }

  public record Report(StudentNewsReportReason reason, Instant createdAt, Instant handledAt, String handledBy, Reporter reporter) {

  }
}
