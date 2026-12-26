package com.twinfang.sejongcampus.mission.infrastructure.repository;

import com.twinfang.sejongcampus.mission.application.dto.AdminMissionEventResponse;
import com.twinfang.sejongcampus.mission.application.dto.MissionEventRequest;
import com.twinfang.sejongcampus.mission.core.EventMethod;
import com.twinfang.sejongcampus.mission.core.MissionEvent;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class MissionEventRepository {

  private final JdbcClient jdbcClient;

  public Optional<MissionEvent> find(UUID id) {
    return jdbcClient.sql("SELECT * FROM mission_event WHERE id = :id")
        .param("id", id)
        .query((rs, row) -> toEvent(rs))
        .optional();
  }

  // 이벤트와 지금까지 받은 수, 이 학생이 끝냈는지
  public record EventProgress(MissionEvent event, int claims, boolean done) {
  }

  // 켜져 있고 끝난 지 오래되지 않은 이벤트. 아직 열리지 않은 것도 있다
  public List<EventProgress> findListed(UUID memberId, Instant endedSince) {
    return jdbcClient.sql("""
            SELECT e.*, (SELECT count(*) FROM mission_claim c WHERE c.event_id = e.id) AS claims,
              EXISTS (SELECT 1 FROM mission_event_progress p WHERE p.event_id = e.id AND p.member_id = :memberId
                AND p.done_at IS NOT NULL) AS done
            FROM mission_event e WHERE e.enabled AND e.ends_at > :endedSince ORDER BY e.ends_at, e.id""")
        .param("memberId", memberId)
        .param("endedSince", time(endedSince))
        .query((rs, row) -> new EventProgress(toEvent(rs), rs.getInt("claims"), rs.getBoolean("done")))
        .list();
  }

  public List<AdminMissionEventResponse> findAll() {
    return jdbcClient.sql("""
            SELECT e.*, count(c.claim_key) AS participants, coalesce(sum(c.amount), 0) AS paid
            FROM mission_event e LEFT JOIN mission_claim c ON c.event_id = e.id
            GROUP BY e.id ORDER BY e.created_at DESC, e.id""")
        .query((rs, row) -> new AdminMissionEventResponse(toEvent(rs), rs.getInt("participants"), rs.getLong("paid")))
        .list();
  }

  public UUID create(MissionEventRequest request, String createdBy) {
    return bind(jdbcClient.sql("""
            INSERT INTO mission_event (title, description, method, url, code, starts_at, ends_at, reward, claim_limit, enabled, created_by)
            VALUES (:title, :description, :method, :url, :code, :startsAt, :endsAt, :reward, :claimLimit, :enabled, :createdBy)
            RETURNING id"""), request)
        .param("createdBy", createdBy)
        .query(UUID.class)
        .single();
  }

  public boolean update(UUID id, MissionEventRequest request) {
    return bind(jdbcClient.sql("""
            UPDATE mission_event SET title = :title, description = :description, method = :method, url = :url, code = :code,
                starts_at = :startsAt, ends_at = :endsAt, reward = :reward, claim_limit = :claimLimit, enabled = :enabled
            WHERE id = :id"""), request)
        .param("id", id)
        .update() == 1;
  }

  // 지급 한도를 세는 동안 다른 학생이 끼어들지 못하게 이벤트 줄을 잠근다
  public void lock(UUID id) {
    jdbcClient.sql("SELECT id FROM mission_event WHERE id = :id FOR UPDATE").param("id", id).query(UUID.class).optional();
  }

  public int countClaims(UUID id) {
    return jdbcClient.sql("SELECT count(*) FROM mission_claim WHERE event_id = :id")
        .param("id", id)
        .query(Integer.class)
        .single();
  }

  public void markDone(UUID eventId, UUID memberId) {
    jdbcClient.sql("""
            INSERT INTO mission_event_progress (event_id, member_id, done_at) VALUES (:eventId, :memberId, now())
            ON CONFLICT (event_id, member_id) DO UPDATE SET done_at = coalesce(mission_event_progress.done_at, now())""")
        .param("eventId", eventId)
        .param("memberId", memberId)
        .update();
  }

  // 코드를 넣어 본 횟수를 먼저 올리고 돌려준다. 한 문장이라 동시에 넣어도 한도를 넘지 못한다. 10분이 지나면 다시 센다
  public int countTry(UUID eventId, UUID memberId, int limit) {
    return jdbcClient.sql("""
            INSERT INTO mission_event_progress AS p (event_id, member_id, tried_count, tried_at)
            VALUES (:eventId, :memberId, 1, now())
            ON CONFLICT (event_id, member_id) DO UPDATE SET
                tried_count = CASE WHEN p.tried_at IS NULL OR p.tried_at < now() - interval '10 minutes' THEN 1
                    ELSE p.tried_count + 1 END,
                tried_at = CASE WHEN p.tried_count >= :limit AND p.tried_at >= now() - interval '10 minutes' THEN p.tried_at
                    ELSE now() END
            RETURNING tried_count""")
        .param("eventId", eventId)
        .param("memberId", memberId)
        .param("limit", limit)
        .query(Integer.class)
        .single();
  }

  private JdbcClient.StatementSpec bind(JdbcClient.StatementSpec statement, MissionEventRequest request) {
    boolean link = request.method() == EventMethod.LINK;
    return statement
        .param("title", request.title().strip())
        .param("description", request.description().strip())
        .param("method", request.method().name())
        .param("url", link ? request.url().strip() : null)
        .param("code", link ? null : request.code().strip())
        .param("startsAt", time(request.startsAt()))
        .param("endsAt", time(request.endsAt()))
        .param("reward", request.reward())
        .param("claimLimit", request.claimLimit())
        .param("enabled", request.enabled());
  }

  private static OffsetDateTime time(Instant instant) {
    return instant.atOffset(ZoneOffset.UTC);
  }

  private static MissionEvent toEvent(ResultSet rs) throws SQLException {
    return new MissionEvent(rs.getObject("id", UUID.class), rs.getString("title"), rs.getString("description"),
        EventMethod.valueOf(rs.getString("method")), rs.getString("url"), rs.getString("code"),
        rs.getObject("starts_at", OffsetDateTime.class).toInstant(), rs.getObject("ends_at", OffsetDateTime.class).toInstant(),
        rs.getInt("reward"), rs.getInt("claim_limit"), rs.getBoolean("enabled"));
  }
}
