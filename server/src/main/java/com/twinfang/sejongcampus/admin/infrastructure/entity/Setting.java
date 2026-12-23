package com.twinfang.sejongcampus.admin.infrastructure.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import lombok.AccessLevel;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;

// 관리자가 바꾼 값만 저장한다. SECRET의 value는 암호문이다
@Entity
@Table(name = "setting")
@Getter
@AllArgsConstructor
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Setting {

  @Id
  @Column(name = "setting_key")
  private String key;

  @Column(name = "setting_value", nullable = false, columnDefinition = "text")
  private String value;

  @Column(nullable = false)
  private Instant updatedAt;

  @Column(nullable = false)
  private String updatedBy;
}
