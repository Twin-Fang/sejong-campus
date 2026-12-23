package com.twinfang.sejongcampus.admin.infrastructure.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

// 설정 변경 기록. SECRET의 value는 암호문이고, 처음 기본값은 바꾼 사람과 시각이 없다
@Entity
@Table(name = "setting_history")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class SettingHistory {

  @Id
  @GeneratedValue(strategy = GenerationType.IDENTITY)
  private Long id;

  @Column(nullable = false)
  private String settingKey;

  @Column(name = "setting_value", columnDefinition = "text")
  private String value;

  private Instant changedAt;

  private String changedBy;

  public SettingHistory(String settingKey, String value, Instant changedAt, String changedBy) {
    this.settingKey = settingKey;
    this.value = value;
    this.changedAt = changedAt;
    this.changedBy = changedBy;
  }
}
