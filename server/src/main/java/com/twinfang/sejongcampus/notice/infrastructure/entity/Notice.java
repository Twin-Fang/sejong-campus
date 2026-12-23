package com.twinfang.sejongcampus.notice.infrastructure.entity;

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
    this.category = request.category();
    this.title = request.title();
    this.content = request.content();
    this.department = request.department();
    this.publishedAt = request.publishedAt();
    this.applyStart = request.applyStart();
    this.applyEnd = request.applyEnd();
    this.url = request.url();
    this.attachments = request.attachments();
  }

  public void reclassify(NoticeReclassifyRequest request) {
    this.category = request.category();
    this.applyStart = request.applyStart();
    this.applyEnd = request.applyEnd();
  }
}
