package com.twinfang.sejongcampus.member.application.service;

import com.twinfang.sejongcampus.member.infrastructure.repository.PresenceRepository;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Component;

/** 학생이 마지막으로 접속한 때를 남긴다. 요청마다 불리므로 한 학생에 1분에 한 번만 저장한다 */
@Slf4j
@Component
@RequiredArgsConstructor
public class PresenceRecorder {

  private static final Duration INTERVAL = Duration.ofMinutes(1);

  private final PresenceRepository presenceRepository;
  private final Map<UUID, Instant> savedAt = new ConcurrentHashMap<>();

  public void record(UUID memberId) {
    Instant now = Instant.now();
    Instant before = savedAt.get(memberId);
    if (before != null && before.plus(INTERVAL).isAfter(now)) {
      return;
    }
    savedAt.put(memberId, now);
    try {
      presenceRepository.save(memberId);
    } catch (DataAccessException e) {
      // 접속 시각을 남기지 못해도 학생이 하던 일은 이어지게 한다
      log.warn("접속 시각을 저장하지 못했습니다", e);
    }
  }
}
