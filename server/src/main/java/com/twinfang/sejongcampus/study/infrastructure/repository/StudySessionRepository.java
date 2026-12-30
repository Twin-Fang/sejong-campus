package com.twinfang.sejongcampus.study.infrastructure.repository;

import static com.twinfang.sejongcampus.study.infrastructure.repository.StudySql.COUNTED_UNTIL;
import static com.twinfang.sejongcampus.study.infrastructure.repository.StudySql.ENDED_AT;
import static com.twinfang.sejongcampus.study.infrastructure.repository.StudySql.END_REASON;
import static com.twinfang.sejongcampus.study.infrastructure.repository.StudySql.LIMIT_AT;
import static com.twinfang.sejongcampus.study.infrastructure.repository.StudySql.RUNNING;

import com.twinfang.sejongcampus.study.core.StudyEndReason;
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

  private static final String SELECT = "SELECT s.id, s.started_at, " + ENDED_AT + " AS ended_at, " + END_REASON + " AS end_reason, "
      + COUNTED_UNTIL + " AS counted_until FROM study_session s ";

  private final JdbcClient jdbcClient;

  /** 도는 기록이 없으면 now 말고는 null이다 */
  public record Current(Instant now, UUID id, Instant startedAt, Instant limitAt) {
  }

  /** 도는 중이면 endedAt과 endReason이 null이고 countedUntil은 지금이다 */
  public record Session(UUID id, Instant startedAt, Instant endedAt, StudyEndReason endReason, Instant countedUntil) {
  }

  public record Reminder(UUID id, UUID memberId, Instant confirmedAt, Instant limitAt) {
  }

  public record Ended(UUID id, UUID memberId, Instant endedAt, StudyEndReason endReason, Long leaveNo) {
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

  /** 마지막에 시작한 기록 */
  public Optional<Session> findLast(UUID memberId) {
    return jdbcClient.sql(SELECT + "WHERE s.member_id = :memberId AND s.removed_at IS NULL ORDER BY s.started_at DESC LIMIT 1")
        .param("memberId", memberId).query(Session.class).optional();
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

  /**
   * 앱을 나간 때를 적는다. 나간 것을 뒤늦게 알려 이미 끝난 기록이면 나간 때로 당긴다.
   * 이미 받은 나감이거나, 그보다 먼저 끝났거나, 관리자가 끝낸 기록이면 그대로 둔다.
   */
  public void leave(UUID id, UUID memberId, long leaveNo, long secondsAgo) {
    jdbcClient.sql("UPDATE study_session s SET leave_no = :leaveNo, left_at = l.at, ended_at = CASE WHEN s.ended_at IS NOT NULL THEN l.at END, "
            + "end_reason = CASE WHEN s.ended_at IS NOT NULL THEN 'LEFT' END "
            + "FROM (SELECT x.id, greatest(x.started_at, now() - :secondsAgo * INTERVAL '1 second') AS at FROM study_session x WHERE x.id = :id) l "
            + "WHERE s.id = l.id AND s.member_id = :memberId AND s.removed_at IS NULL AND s.end_reason IS DISTINCT FROM 'ADMIN' "
            + "AND (s.leave_no IS NULL OR s.leave_no < :leaveNo) AND l.at <= " + COUNTED_UNTIL)
        .param("id", id).param("memberId", memberId).param("leaveNo", leaveNo).param("secondsAgo", secondsAgo).update();
  }

  /**
   * 10초 안에 돌아온 기록을 잇는다. 알림이 늦어 그사이 끝냈으면 다시 돌게 한다.
   * 그 뒤에 또 나갔거나 다른 기록을 시작했으면 그대로 둔다. 나갔다는 요청이 더 늦게 와도 번호로 걸러진다.
   */
  public void comeBack(UUID id, UUID memberId, long leaveNo) {
    jdbcClient.sql("UPDATE study_session s SET leave_no = :leaveNo, left_at = NULL, ended_at = CASE WHEN s.end_reason = 'LEFT' THEN NULL ELSE s.ended_at END, "
            + "end_reason = CASE WHEN s.end_reason = 'LEFT' THEN NULL ELSE s.end_reason END "
            + "WHERE s.id = :id AND s.member_id = :memberId AND s.removed_at IS NULL AND (s.leave_no IS NULL OR s.leave_no <= :leaveNo) "
            + "AND NOT EXISTS (SELECT 1 FROM study_session n WHERE n.member_id = s.member_id AND n.started_at > s.started_at)")
        .param("id", id).param("memberId", memberId).param("leaveNo", leaveNo).update();
  }

  /** 이미 끝났거나 한도를 넘겼거나 앱을 나갔으면 reason이 아니라 그것이 까닭이 된다 */
  public void end(UUID id, StudyEndReason reason) {
    end("s.id = :id", id, reason);
  }

  public void endOverdue(UUID memberId) {
    end("s.member_id = :id AND NOT " + RUNNING, memberId, StudyEndReason.LIMIT);
  }

  /** 한도를 넘겼거나 앱을 나간 기록을 모두 끝내고 준다. 서버 두 대가 함께 불러도 한쪽만 받는다. 돌아왔다는 요청이 오는 중일 수 있어 5초 더 기다린다 */
  public List<Ended> endAllOverdue() {
    return end("(" + LIMIT_AT + " <= now() OR s.left_at + INTERVAL '15 seconds' <= now())", null, StudyEndReason.LIMIT);
  }

  // 도는 기록을 끝내는 곳은 여기뿐이다. 늦게 끝내도 한도나 나간 때까지만 인정한다
  private List<Ended> end(String condition, UUID id, StudyEndReason reason) {
    return jdbcClient.sql("UPDATE study_session s SET ended_at = " + COUNTED_UNTIL + ", end_reason = " + StudySql.endReason(":reason")
            + " WHERE s.ended_at IS NULL AND " + condition + " RETURNING s.id, s.member_id, s.ended_at, s.end_reason, s.leave_no")
        .param("id", id).param("reason", reason.name()).query(Ended.class).list();
  }

  /** 한도가 10분 안으로 남은 기록에 알린 표시를 하고 준다. 서버 두 대가 함께 불러도 한쪽만 받는다 */
  public List<Reminder> takeReminders() {
    return jdbcClient.sql("UPDATE study_session s SET reminded_at = now() WHERE s.reminded_at IS NULL AND " + RUNNING + " AND " + LIMIT_AT
            + " <= now() + INTERVAL '10 minutes' RETURNING s.id, s.member_id, s.confirmed_at, " + LIMIT_AT + " AS limit_at")
        .query(Reminder.class).list();
  }
}
