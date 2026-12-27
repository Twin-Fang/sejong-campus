package com.twinfang.sejongcampus.event.core;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 신청을 받는 행사 하나. hostId는 동아리나 단체의 id다.
 * lastNumber는 저장된 가장 큰 신청 번호이고, Redis가 이보다 뒤처졌으면 옛 상태로 돌아간 것이다
 */
public record EntryEvent(UUID id, EventHostType hostType, UUID hostId, String hostName, String name, String description, String place,
    Instant receiveStartsAt, Instant receiveEndsAt, int capacity, String method, Instant opensAt, Instant closesAt, Integer lateMinutes,
    boolean leaveAllowed, List<String> departments, Integer applicantCount, Instant decidedAt, Instant alarmedAt, Instant canceledAt,
    int lastNumber) implements EntryTarget {

  /** 자리가 났다는 알림을 받고 와야 하는 시간 */
  public static final Duration PROMOTED_LIMIT = Duration.ofMinutes(10);

  public boolean canceled() {
    return canceledAt != null;
  }

  public boolean opened() {
    return !Instant.now().isBefore(opensAt);
  }

  public boolean closed() {
    return !Instant.now().isBefore(closesAt);
  }

  public boolean ended() {
    return !Instant.now().isBefore(receiveEndsAt);
  }

  /** 이때가 지나면 다음 순번에게 넘길 수 있다. 정한 시간이 없으면 null이다 */
  public Instant receiveBy(Instant promotedAt) {
    Instant late = lateMinutes == null ? null : receiveStartsAt.plus(Duration.ofMinutes(lateMinutes));
    if (promotedAt == null || promotedAt.isBefore(receiveStartsAt)) {
      return late;
    }
    Instant promoted = promotedAt.plus(PROMOTED_LIMIT);
    return late != null && late.isAfter(promoted) ? late : promoted;
  }

  /** 조건이 바뀌면 전에 확인한 결과를 쓰지 않게 하는 값 */
  public String conditionKey() {
    return Integer.toHexString((leaveAllowed + String.join("|", departments)).hashCode());
  }
}
