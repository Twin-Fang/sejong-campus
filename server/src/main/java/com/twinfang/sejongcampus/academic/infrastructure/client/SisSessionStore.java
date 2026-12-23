package com.twinfang.sejongcampus.academic.infrastructure.client;

import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;
import tools.jackson.databind.json.JsonMapper;

// 비밀번호를 저장하지 않으므로 로그인할 때 만든 학사정보시스템 접속을 메모리에만 잠시 둔다
@Component
@RequiredArgsConstructor
public class SisSessionStore {

  // 학교 화면이 보여 주는 자동 로그아웃 시간과 같다
  private static final Duration IDLE_LIMIT = Duration.ofMinutes(30);

  private record Entry(SisSession session, Instant usedAt) {
  }

  private final JsonMapper jsonMapper;
  private final Map<String, Entry> entries = new ConcurrentHashMap<>();

  public SisSession connect(String studentId, String password) {
    entries.values().removeIf(this::isExpired);
    SisSession session = new SisSession(jsonMapper, studentId, password);
    entries.put(studentId, new Entry(session, Instant.now()));
    return session;
  }

  public Optional<SisSession> find(String studentId) {
    return Optional.ofNullable(entries.computeIfPresent(studentId,
        (id, entry) -> isExpired(entry) ? null : new Entry(entry.session(), Instant.now()))).map(Entry::session);
  }

  public void remove(String studentId) {
    entries.remove(studentId);
  }

  private boolean isExpired(Entry entry) {
    return entry.usedAt().plus(IDLE_LIMIT).isBefore(Instant.now());
  }
}
