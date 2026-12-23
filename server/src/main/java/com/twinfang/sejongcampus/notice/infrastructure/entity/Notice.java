package com.twinfang.sejongcampus.notice.infrastructure.entity;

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
  private String category;

  @Column(nullable = false, updatable = false)
  private String articleNo;

  @Column(nullable = false)
  private String title;

  @Column(nullable = false)
  private String content;

  @Column(nullable = false)
  private String department;

  @Column(nullable = false)
  private LocalDate publishedAt;

  @Column(nullable = false)
  private String url;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private List<NoticeAttachment> attachments;

  public Notice(String category, String articleNo) {
    this.category = category;
    this.articleNo = articleNo;
  }

  public void update(String title, String content, String department, LocalDate publishedAt, String url,
      List<NoticeAttachment> attachments) {
    this.title = title;
    this.content = content;
    this.department = department;
    this.publishedAt = publishedAt;
    this.url = url;
    this.attachments = attachments;
  }
}
