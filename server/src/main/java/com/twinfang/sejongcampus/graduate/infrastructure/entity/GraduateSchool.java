package com.twinfang.sejongcampus.graduate.infrastructure.entity;

import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import com.twinfang.sejongcampus.graduate.core.GraduateSchoolResult;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import java.time.Instant;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Getter
@Entity
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class GraduateSchool extends BaseEntity {

  @Column(nullable = false, updatable = false)
  private String name;

  @Column(nullable = false)
  private String contentHash;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private GraduateSchoolResult result;

  // 홈페이지를 마지막으로 확인한 때. 내용이 그대로여도 바뀐다
  @Column(nullable = false)
  private Instant checkedAt;

  public GraduateSchool(String name) {
    this.name = name;
  }

  public void update(String contentHash, GraduateSchoolResult result) {
    this.contentHash = contentHash;
    this.result = result;
  }

  public void check() {
    this.checkedAt = Instant.now();
  }
}
