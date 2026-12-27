package com.twinfang.sejongcampus.academic.infrastructure.client;

import com.twinfang.sejongcampus.common.infrastructure.client.SchoolGate;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;
import tools.jackson.databind.json.JsonMapper;

// 학사정보시스템 접속은 메모리에만 잠시 둔다. 끊기면 SchoolSessionService가 다시 잇는다
@Component
@RequiredArgsConstructor
public class SisSessionStore {

  // 학교 화면이 보여 주는 자동 로그아웃 시간과 같다
  private static final Duration IDLE_LIMIT = Duration.ofMinutes(30);

  private record Entry(SisSession session, Instant usedAt) {
  }

  private final SchoolGate schoolGate;
  private final JsonMapper jsonMapper;
  private final Map<String, Entry> entries = new ConcurrentHashMap<>();

  public SisSession connect(String studentId, String password) {
    entries.values().removeIf(this::isExpired);
    SisSession session = new SisSession(schoolGate, jsonMapper, studentId, password);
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

  // 그사이 다시 이은 접속은 지우지 않는다
  public void remove(String studentId, SisSession session) {
    entries.computeIfPresent(studentId, (id, entry) -> entry.session() == session ? null : entry);
  }

  private boolean isExpired(Entry entry) {
    return entry.usedAt().plus(IDLE_LIMIT).isBefore(Instant.now());
  }
}
