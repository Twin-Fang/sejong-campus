package com.twinfang.sejongcampus.notification.infrastructure.entity;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import java.time.LocalTime;
import java.util.HashMap;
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

  // 학생이 바꾼 것만 이름으로 담는다. 배포하는 동안 이전 서버가 모르는 이름을 만나도 읽을 수 있게 글자로 둔다
  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private Map<String, Boolean> domains = Map.of();

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private Map<String, Boolean> kinds = Map.of();

  // 비어 있으면(null) 회원의 관심 분야를 그대로 따른다
  @Enumerated(EnumType.STRING)
  private List<Interest> interests;

  @JdbcTypeCode(SqlTypes.JSON)
  @Column(nullable = false)
  private List<String> keywords = List.of();

  @Column(nullable = false)
  private boolean quietEnabled = true;

  @Column(nullable = false)
  private LocalTime quietStart = LocalTime.of(22, 0);

  @Column(nullable = false)
  private LocalTime quietEnd = LocalTime.of(8, 0);

  public NotificationSetting(UUID memberId) {
    this.memberId = memberId;
  }

  /** 전체, 도메인, 종류가 모두 켜져 있는지. 관심 분야로 켜는 종류는 interestsOr로 확인한다 */
  public boolean isOn(NotificationKind kind) {
    return isOn(kind.getDomain()) && isSelected(kind);
  }

  public boolean isOn(NotificationDomain domain) {
    return enabled && isSelected(domain);
  }

  public boolean isSelected(NotificationDomain domain) {
    return domains.getOrDefault(domain.name(), true);
  }

  public boolean isSelected(NotificationKind kind) {
    return kinds.getOrDefault(kind.name(), kind.isDefaultEnabled());
  }

  public List<Interest> interestsOr(List<Interest> memberInterests) {
    return interests == null ? memberInterests : interests;
  }

  /** 소리 없이 받는 시간인지. 밤 10시부터 아침 8시처럼 자정을 넘길 수 있다 */
  public boolean isQuietAt(LocalTime time) {
    if (!quietEnabled) {
      return false;
    }
    boolean afterStart = !time.isBefore(quietStart), beforeEnd = time.isBefore(quietEnd);
    return quietStart.isBefore(quietEnd) ? afterStart && beforeEnd : afterStart || beforeEnd;
  }

  public void changeEnabled(boolean enabled) {
    this.enabled = enabled;
  }

  public void changeDomains(Map<NotificationDomain, Boolean> changes) {
    domains = merge(domains, changes);
  }

  public void changeKinds(Map<NotificationKind, Boolean> changes) {
    kinds = merge(kinds, changes);
  }

  public void changeInterests(List<Interest> interests) {
    this.interests = interests;
  }

  public void changeKeywords(List<String> keywords) {
    this.keywords = keywords;
  }

  public void changeQuiet(boolean quietEnabled, LocalTime quietStart, LocalTime quietEnd) {
    this.quietEnabled = quietEnabled;
    this.quietStart = quietStart;
    this.quietEnd = quietEnd;
  }

  private static Map<String, Boolean> merge(Map<String, Boolean> current, Map<? extends Enum<?>, Boolean> changes) {
    Map<String, Boolean> next = new HashMap<>(current);
    changes.forEach((key, value) -> next.put(key.name(), value));
    return next;
  }
}
