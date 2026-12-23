package com.twinfang.sejongcampus.notice.infrastructure.entity;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.application.dto.request.NoticeCorrectionRequest;
import com.twinfang.sejongcampus.notice.application.dto.request.NoticeReclassifyRequest;
import com.twinfang.sejongcampus.notice.application.dto.request.NoticeUpsertRequest;
import com.twinfang.sejongcampus.notice.core.ApplyPeriod;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Objects;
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

  // 마감 시각(HH:mm). 모르면 null이다
  private String applyEndTime;

  // 신청받는 글인지. 분석하지 않았거나 알 수 없으면 null이다
  private Boolean accepting;

  // 워커가 규칙으로 읽은 값. 위의 분야와 신청 기간은 이 값과 AI가 읽은 값으로 정한다
  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private Interest ruleCategory;

  private LocalDate ruleApplyStart;

  private LocalDate ruleApplyEnd;

  // 관리자가 고친 적이 없으면 null이다
  private Instant correctedAt;

  private String correctedBy;

  // 학교가 원문을 지운 것을 확인한 때. 원문이 있거나 확인하지 않았으면 null이다
  private Instant sourceGoneAt;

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
    // 방금 읽어 온 글이라 원문이 있다
    this.sourceGoneAt = null;
  }

  public void reclassify(NoticeReclassifyRequest request) {
    this.ruleCategory = request.category();
    this.ruleApplyStart = request.applyStart();
    this.ruleApplyEnd = request.applyEnd();
  }

  // 분야, 신청 기간, 신청받는 글인지를 정하는 유일한 곳. 관리자가 고친 값은 그대로 둔다
  public void resolve(AnalysisResult analysis) {
    if (correctedAt != null) {
      this.applyEndTime = resolveEndTime(analysis);
      return;
    }
    this.accepting = analysis == null ? null : analysis.accepting();
    this.category = resolveCategory(analysis);
    ApplyPeriod period = resolvePeriod(analysis);
    this.applyStart = period.start();
    this.applyEnd = period.end();
    this.applyEndTime = resolveEndTime(analysis);
  }

  public void correct(NoticeCorrectionRequest request, AnalysisResult analysis, String adminName) {
    this.category = request.category();
    this.applyStart = request.applyStart();
    this.applyEnd = request.applyEnd();
    this.applyEndTime = resolveEndTime(analysis);
    // 마감일을 정한 공지가 '신청받지 않는 글'로 남으면 홈의 신청 가능 목록에서 빠진다
    if (applyEnd != null) {
      this.accepting = true;
    }
    this.correctedAt = Instant.now();
    this.correctedBy = adminName;
  }

  // 분석이 읽은 마감일이 저장된 마감일과 다르면 그 시각을 믿을 수 없다. HH:mm이 아니면 견줄 수 없고,
  // 00:00은 그날 밤 자정을 적은 것일 수 있어 모른다고 본다
  private String resolveEndTime(AnalysisResult analysis) {
    AnalysisResult.ApplyDate end = analysis == null ? null : analysis.applyEnd();
    return end != null && end.time() != null && end.time().matches("(?!00:00)\\d{2}:\\d{2}")
        && end.date().equals(Objects.toString(applyEnd, null)) ? end.time() : null;
  }

  // 원문 근거가 확인된 AI 값을 먼저 쓰고, 없으면 규칙 값을 쓴다
  public Interest resolveCategory(AnalysisResult analysis) {
    return analysis == null || analysis.category() == null ? ruleCategory : analysis.category().code();
  }

  public ApplyPeriod resolvePeriod(AnalysisResult analysis) {
    if (analysis != null && Boolean.FALSE.equals(analysis.accepting())) {
      return new ApplyPeriod(null, null);
    }
    return analysis == null || analysis.applyEnd() == null ? rulePeriod() : ApplyPeriod.from(analysis);
  }

  public ApplyPeriod rulePeriod() {
    return new ApplyPeriod(ruleApplyStart, ruleApplyEnd);
  }
}
