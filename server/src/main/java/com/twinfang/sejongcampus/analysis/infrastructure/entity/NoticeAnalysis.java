package com.twinfang.sejongcampus.analysis.infrastructure.entity;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Getter
@Entity
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class NoticeAnalysis extends BaseEntity {

  @Column(nullable = false, updatable = false)
  private UUID noticeId;

  @Column(nullable = false)
  private String contentHash;

  @Column(nullable = false)
  private String model;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private AnalysisResult result;

  public NoticeAnalysis(UUID noticeId) {
    this.noticeId = noticeId;
  }

  public void update(String contentHash, String model, AnalysisResult result) {
    this.contentHash = contentHash;
    this.model = model;
    this.result = result;
  }
}
