package com.twinfang.sejongcampus.search.infrastructure.entity;

import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse;
import com.twinfang.sejongcampus.search.core.AnswerVersion;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Getter
@Entity
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class AnswerComparison extends BaseEntity {

  @Column(nullable = false, updatable = false)
  private UUID questionHistoryId;

  @Column(nullable = false, updatable = false, columnDefinition = "text")
  private String currentPrompt;

  @Column(nullable = false, updatable = false, columnDefinition = "text")
  private String candidatePrompt;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false, updatable = false)
  private SearchResponse currentResponse;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false, updatable = false)
  private SearchResponse candidateResponse;

  @Enumerated(EnumType.STRING)
  private AnswerVersion chosen;

  public AnswerComparison(UUID questionHistoryId, String currentPrompt, String candidatePrompt,
      SearchResponse currentResponse, SearchResponse candidateResponse) {
    this.questionHistoryId = questionHistoryId;
    this.currentPrompt = currentPrompt;
    this.candidatePrompt = candidatePrompt;
    this.currentResponse = currentResponse;
    this.candidateResponse = candidateResponse;
  }

  public void choose(AnswerVersion version) {
    this.chosen = version;
  }

  public SearchResponse getChosenResponse() {
    return chosen == AnswerVersion.CANDIDATE ? candidateResponse : currentResponse;
  }
}
