package com.twinfang.sejongcampus.community.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.RestrictionResponse;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class CommunityRestrictionRepository {

  // 신고 목록에서도 같은 조건으로 읽는다
  static final String ACTIVE = "(s.lifted_at IS NULL AND s.restricted_until > now())";

  private final JdbcClient jdbcClient;

  public Optional<Instant> findRestrictedUntil(UUID memberId) {
    return jdbcClient.sql("""
            SELECT s.restricted_until FROM community_restriction s JOIN member m ON m.student_id = s.student_id
            WHERE m.id = :memberId AND """ + ACTIVE + " ORDER BY s.restricted_until DESC LIMIT 1")
        .param("memberId", memberId)
        .query((rs, row) -> rs.getTimestamp("restricted_until").toInstant())
        .optional();
  }

  public List<RestrictionResponse> findActive() {
    return jdbcClient.sql("""
            SELECT s.id, s.student_id, m.name, s.restricted_until, s.created_by, s.created_at
            FROM community_restriction s LEFT JOIN member m ON m.student_id = s.student_id
            WHERE """ + ACTIVE + " ORDER BY s.created_at DESC, s.id")
        .query((rs, row) -> new RestrictionResponse(rs.getObject("id", UUID.class), rs.getString("student_id"),
            rs.getString("name"), rs.getTimestamp("restricted_until").toInstant(), rs.getString("created_by"),
            rs.getTimestamp("created_at").toInstant()))
        .list();
  }

  public void create(String studentId, int days, String adminName) {
    jdbcClient.sql("""
            INSERT INTO community_restriction (student_id, restricted_until, created_by)
            VALUES (:studentId, now() + make_interval(days => :days), :adminName)""")
        .param("studentId", studentId)
        .param("days", days)
        .param("adminName", adminName)
        .update();
  }

  public Optional<String> findStudentId(UUID restrictionId) {
    return jdbcClient.sql("SELECT student_id FROM community_restriction WHERE id = :restrictionId")
        .param("restrictionId", restrictionId)
        .query(String.class)
        .optional();
  }

  public void lift(String studentId, String adminName) {
    jdbcClient.sql("UPDATE community_restriction s SET lifted_at = now(), lifted_by = :adminName WHERE s.student_id = :studentId AND "
            + ACTIVE)
        .param("adminName", adminName)
        .param("studentId", studentId)
        .update();
  }
}
