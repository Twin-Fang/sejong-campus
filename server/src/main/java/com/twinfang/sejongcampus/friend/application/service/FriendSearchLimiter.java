package com.twinfang.sejongcampus.friend.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.friend.infrastructure.repository.FriendSearchCountRepository;
import com.twinfang.sejongcampus.friend.infrastructure.repository.FriendSearchCountRepository.SearchCount;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 학번을 차례로 넣어 학생 명단을 모으지 못하게 막는다 */
@Component
@RequiredArgsConstructor
public class FriendSearchLimiter {

  private static final int MINUTE_LIMIT = 10;
  private static final int DAILY_LIMIT = 100;
  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final FriendSearchCountRepository searchCountRepository;

  public void check(UUID memberId) {
    SearchCount count = searchCountRepository.increase(memberId, LocalDate.now(SEOUL), Instant.now().truncatedTo(ChronoUnit.MINUTES));
    if (count.dayCount() > DAILY_LIMIT) {
      throw new CustomException(ErrorCode.FRIEND_SEARCH_LIMIT, "오늘 찾을 수 있는 횟수를 모두 썼어요. 내일 다시 찾거나 QR로 친구를 추가해 주세요.");
    }
    if (count.minuteCount() > MINUTE_LIMIT) {
      throw new CustomException(ErrorCode.FRIEND_SEARCH_LIMIT);
    }
  }
}
