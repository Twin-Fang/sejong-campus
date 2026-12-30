package com.twinfang.sejongcampus.study.infrastructure.repository;

import static com.twinfang.sejongcampus.study.infrastructure.repository.StudySql.COUNTED_UNTIL;
import static com.twinfang.sejongcampus.study.infrastructure.repository.StudySql.ENDED_AT;
import static com.twinfang.sejongcampus.study.infrastructure.repository.StudySql.LIMIT_AT;
import static com.twinfang.sejongcampus.study.infrastructure.repository.StudySql.RUNNING;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class StudySessionRepository {

  private static final String SELECT = "SELECT s.id, s.started_at, " + ENDED_AT + " AS ended_at, " + COUNTED_UNTIL + " AS counted_until FROM study_session s ";

  private final JdbcClient jdbcClient;

  /** 도는 기록이 없으면 now 말고는 null이다 */
  public record Current(Instant now, UUID id, Instant startedAt, Instant limitAt) {
  }

  /** 도는 중이면 endedAt이 null이고 countedUntil은 지금이다 */
  public record Session(UUID id, Instant startedAt, Instant endedAt, Instant countedUntil) {
  }

  public record Reminder(UUID id, UUID memberId, Instant confirmedAt, Instant limitAt) {
  }

  public Current findCurrent(UUID memberId) {
    return jdbcClient.sql("SELECT now() AS now, s.id, s.started_at, " + LIMIT_AT + " AS limit_at "
            + "FROM (SELECT 1) one LEFT JOIN study_session s ON s.member_id = :memberId AND " + RUNNING)
        .param("memberId", memberId).query(Current.class).single();
  }

  public long sumSince(UUID memberId, Instant from) {
    return jdbcClient.sql("SELECT " + StudySql.sumSince(":from") + " FROM study_session s "
            + "WHERE s.member_id = :memberId AND s.removed_at IS NULL AND (s.ended_at IS NULL OR s.ended_at > :from)")
        .param("memberId", memberId).param("from", Timestamp.from(from)).query(Long.class).single();
  }

  /** 관리자가 지운 기록은 없는 것으로 본다 */
  public Optional<Session> find(UUID id, UUID memberId) {
    return jdbcClient.sql(SELECT + "WHERE s.id = :id AND s.member_id = :memberId AND s.removed_at IS NULL")
        .param("id", id).param("memberId", memberId).query(Session.class).optional();
  }

  /** 두 시각 사이와 겹치는 기록을 새것부터 준다 */
  public List<Session> findBetween(UUID memberId, Instant from, Instant to) {
    return jdbcClient.sql(SELECT + "WHERE s.member_id = :memberId AND s.removed_at IS NULL AND s.started_at < :to AND " + COUNTED_UNTIL
            + " > :from ORDER BY s.started_at DESC, s.id")
        .param("memberId", memberId).param("from", Timestamp.from(from)).param("to", Timestamp.from(to)).query(Session.class).list();
  }

  /** 이미 도는 기록이 있으면 만들지 않는다 */
  public void start(UUID memberId) {
    jdbcClient.sql("INSERT INTO study_session (member_id) VALUES (:memberId) ON CONFLICT (member_id) WHERE ended_at IS NULL DO NOTHING")
        .param("memberId", memberId).update();
  }

  /** 도는 기록이 아니면 false다 */
  public boolean confirm(UUID id, UUID memberId) {
    return jdbcClient.sql("UPDATE study_session s SET confirmed_at = now(), reminded_at = NULL WHERE s.id = :id AND s.member_id = :memberId AND " + RUNNING)
        .param("id", id).param("memberId", memberId).update() == 1;
  }

  public void end(UUID id) {
    end("s.id = :id", id);
  }

  public void endOverdue(UUID memberId) {
    end("s.member_id = :id AND " + LIMIT_AT + " <= now()", memberId);
  }

  public void endAllOverdue() {
    end(LIMIT_AT + " <= now()", null);
  }

  // 기록을 끝내는 곳은 여기뿐이다. 늦게 끝내도 한도까지만 인정한다
  private void end(String condition, UUID id) {
    jdbcClient.sql("UPDATE study_session s SET ended_at = " + COUNTED_UNTIL + " WHERE s.ended_at IS NULL AND " + condition).param("id", id).update();
  }

  /** 한도가 10분 안으로 남은 기록에 알린 표시를 하고 준다. 서버 두 대가 함께 불러도 한쪽만 받는다 */
  public List<Reminder> takeReminders() {
    return jdbcClient.sql("UPDATE study_session s SET reminded_at = now() WHERE s.reminded_at IS NULL AND " + RUNNING + " AND " + LIMIT_AT
            + " <= now() + INTERVAL '10 minutes' RETURNING s.id, s.member_id, s.confirmed_at, " + LIMIT_AT + " AS limit_at")
        .query(Reminder.class).list();
  }
}
