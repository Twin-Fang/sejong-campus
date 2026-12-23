package com.twinfang.sejongcampus.search.infrastructure.entity;

import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import com.twinfang.sejongcampus.search.application.dto.response.SearchResponse;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

// Claude가 답한 질문만 남긴다. 오늘 쓴 질문 횟수도 이 기록으로 센다
@Getter
@Entity
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class QuestionHistory extends BaseEntity {

  @Column(nullable = false, updatable = false)
  private UUID memberId;

  @Column(nullable = false, updatable = false, columnDefinition = "text")
  private String question;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false, updatable = false)
  private SearchResponse response;

  public QuestionHistory(UUID memberId, String question, SearchResponse response) {
    this.memberId = memberId;
    this.question = question;
    this.response = response;
  }
}
