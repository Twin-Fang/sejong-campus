package com.twinfang.sejongcampus.campus.infrastructure.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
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

// 관리자가 정한 값이다. 분석 결과와 따로 두어 공지를 다시 분석해도 남는다
@Entity
@Getter
@AllArgsConstructor
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class CampusEventOverride {

  @Id
  private UUID noticeId;

  // 행사에서만 뺀다. 건물의 관련 공지에는 남는다
  @Column(nullable = false)
  private boolean hidden;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private List<String> buildings;

  @Column(nullable = false)
  private Instant updatedAt;

  @Column(nullable = false)
  private String updatedBy;
}
