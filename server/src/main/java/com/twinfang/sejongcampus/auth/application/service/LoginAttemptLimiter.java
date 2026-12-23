package com.twinfang.sejongcampus.auth.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.stereotype.Component;

// 우리 서비스를 거쳐 학생의 포털 계정이 잠기지 않도록 하루에 틀릴 수 있는 횟수를 막는다
@Component
public class LoginAttemptLimiter {

  private static final int DAILY_LIMIT = 3;
  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final Map<String, Integer> failures = new ConcurrentHashMap<>();
  private LocalDate countedDate = LocalDate.now(SEOUL);

  public synchronized void check(String address, String studentId) {
    LocalDate today = LocalDate.now(SEOUL);
    if (!today.equals(countedDate)) {
      failures.clear();
      countedDate = today;
    }
    if (failures.getOrDefault(key(address, studentId), 0) >= DAILY_LIMIT) {
      throw new CustomException(ErrorCode.TOO_MANY_ATTEMPTS);
    }
  }

  public void recordFailure(String address, String studentId) {
    failures.merge(key(address, studentId), 1, Integer::sum);
  }

  private String key(String address, String studentId) {
    return address + "|" + studentId;
  }
}
