package com.twinfang.sejongcampus.notification.infrastructure.entity;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notification.core.NotificationOption;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class NotificationSetting {

  @Id
  private UUID memberId;

  @Column(nullable = false)
  private boolean enabled = true;

  // 학생이 바꾼 종류만 담는다
  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private Map<NotificationOption, Boolean> options = Map.of();

  // 비어 있으면(null) 회원의 관심 분야를 그대로 따른다
  @Enumerated(EnumType.STRING)
  private List<Interest> interests;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private List<String> keywords = List.of();

  public NotificationSetting(UUID memberId) {
    this.memberId = memberId;
  }

  public boolean isOn(NotificationOption option) {
    return options.getOrDefault(option, option.isDefaultEnabled());
  }

  public List<Interest> interestsOr(List<Interest> memberInterests) {
    return interests == null ? memberInterests : interests;
  }

  public void changeEnabled(boolean enabled) {
    this.enabled = enabled;
  }

  public void changeOptions(Map<NotificationOption, Boolean> changes) {
    Map<NotificationOption, Boolean> next = new EnumMap<>(NotificationOption.class);
    next.putAll(options);
    next.putAll(changes);
    options = next;
  }

  public void changeInterests(List<Interest> interests) {
    this.interests = interests;
  }

  public void changeKeywords(List<String> keywords) {
    this.keywords = keywords;
  }
}
