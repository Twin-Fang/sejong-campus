package com.twinfang.sejongcampus.search.application.service;

import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.stereotype.Component;

// 답변마다 Claude 비용이 들어 학생마다 하루 질문 수를 막는다
@Component
public class QuestionLimiter {

  private static final int DAILY_LIMIT = 10;
  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final Map<UUID, Integer> counts = new ConcurrentHashMap<>();
  private LocalDate countedDate = LocalDate.now(SEOUL);

  public synchronized int remaining(UUID memberId) {
    LocalDate today = LocalDate.now(SEOUL);
    if (!today.equals(countedDate)) {
      counts.clear();
      countedDate = today;
    }
    return Math.max(0, DAILY_LIMIT - counts.getOrDefault(memberId, 0));
  }

  public synchronized int use(UUID memberId) {
    counts.merge(memberId, 1, Integer::sum);
    return remaining(memberId);
  }
}
