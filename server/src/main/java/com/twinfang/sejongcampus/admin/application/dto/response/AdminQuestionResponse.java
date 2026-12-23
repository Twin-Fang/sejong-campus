package com.twinfang.sejongcampus.admin.application.dto.response;

import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse;
import com.twinfang.sejongcampus.search.infrastructure.entity.QuestionHistory;
import java.time.Instant;
import java.util.UUID;

public record AdminQuestionResponse(UUID id, UUID memberId, String studentId, String name, String question,
    SearchResponse response, Instant askedAt) {

  public static AdminQuestionResponse of(QuestionHistory history, Member member) {
    return new AdminQuestionResponse(history.getId(), member.getId(), member.getStudentId(), member.getName(),
        history.getQuestion(), history.getResponse(), history.getCreatedAt());
  }
}
