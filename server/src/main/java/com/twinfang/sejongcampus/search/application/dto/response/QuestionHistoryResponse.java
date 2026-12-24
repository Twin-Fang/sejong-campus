package com.twinfang.sejongcampus.search.application.dto.response;

import com.twinfang.sejongcampus.search.infrastructure.entity.QuestionHistory;
import java.time.Instant;
import java.util.UUID;

public record QuestionHistoryResponse(UUID id, String question, SearchResponse response, Instant askedAt, boolean reported) {

  public static QuestionHistoryResponse of(QuestionHistory history, boolean reported) {
    return new QuestionHistoryResponse(history.getId(), history.getQuestion(), history.getResponse(), history.getCreatedAt(),
        reported);
  }
}
