package com.twinfang.sejongcampus.notice.infrastructure.entity;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.application.dto.request.NoticeReclassifyRequest;
import com.twinfang.sejongcampus.notice.application.dto.request.NoticeUpsertRequest;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import java.time.LocalDate;
import java.util.List;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Getter
@Entity
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Notice extends BaseEntity {

  @Column(nullable = false, updatable = false)
  private String source;

  @Column(nullable = false, updatable = false)
  private String articleNo;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private Interest category;

  @Column(nullable = false)
  private String title;

  @Column(nullable = false)
  private String content;

  @Column(nullable = false)
  private String department;

  @Column(nullable = false)
  private LocalDate publishedAt;

  private LocalDate applyStart;

  private LocalDate applyEnd;

  // 신청받는 글인지. 분석하지 않았거나 알 수 없으면 null이다
  private Boolean accepting;

  // 워커가 규칙으로 읽은 값. 위의 분야와 신청 기간은 이 값과 AI가 읽은 값으로 정한다
  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private Interest ruleCategory;

  private LocalDate ruleApplyStart;

  private LocalDate ruleApplyEnd;

  @Column(nullable = false)
  private String url;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private List<NoticeAttachment> attachments;

  public Notice(String source, String articleNo) {
    this.source = source;
    this.articleNo = articleNo;
  }

  public void update(NoticeUpsertRequest request) {
    this.ruleCategory = request.category();
    this.title = request.title();
    this.content = request.content();
    this.department = request.department();
    this.publishedAt = request.publishedAt();
    this.ruleApplyStart = request.applyStart();
    this.ruleApplyEnd = request.applyEnd();
    this.url = request.url();
    this.attachments = request.attachments();
  }

  public void reclassify(NoticeReclassifyRequest request) {
    this.ruleCategory = request.category();
    this.ruleApplyStart = request.applyStart();
    this.ruleApplyEnd = request.applyEnd();
  }

  // 분야, 신청 기간, 신청받는 글인지를 정하는 유일한 곳. 원문 근거가 확인된 AI 값을 먼저 쓰고, 없으면 규칙 값을 쓴다
  public void resolve(AnalysisResult analysis) {
    this.accepting = analysis == null ? null : analysis.accepting();
    this.category = analysis == null || analysis.category() == null ? ruleCategory : analysis.category().code();
    if (Boolean.FALSE.equals(accepting)) {
      this.applyStart = null;
      this.applyEnd = null;
    } else if (analysis != null && analysis.applyEnd() != null) {
      this.applyStart = analysis.applyStart() == null ? null : LocalDate.parse(analysis.applyStart().date());
      this.applyEnd = LocalDate.parse(analysis.applyEnd().date());
    } else {
      this.applyStart = ruleApplyStart;
      this.applyEnd = ruleApplyEnd;
    }
  }
}
