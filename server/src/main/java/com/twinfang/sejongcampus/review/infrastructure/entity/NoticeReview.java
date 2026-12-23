package com.twinfang.sejongcampus.review.infrastructure.entity;

import com.twinfang.sejongcampus.review.core.ReviewStatus;
import com.twinfang.sejongcampus.review.core.ReviewType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

// 관리자가 처리한 건이다. 미처리 건은 저장하지 않고 조회할 때 찾는다
@Entity
@Getter
@AllArgsConstructor
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class NoticeReview {

  @Id
  private UUID id;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private ReviewType type;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private ReviewStatus status;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private List<UUID> noticeIds;

  @Column(nullable = false)
  private Instant createdAt;

  @Column(nullable = false)
  private Instant handledAt;

  @Column(nullable = false)
  private String handledBy;
}
