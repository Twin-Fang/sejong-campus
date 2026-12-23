package com.twinfang.sejongcampus.member.infrastructure.repository;

import com.twinfang.sejongcampus.member.application.dto.response.SuspensionResponse;
import com.twinfang.sejongcampus.member.core.SuspensionScope;
import java.sql.Types;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class SuspensionRepository {

  private static final String ACTIVE = "s.lifted_at IS NULL AND (s.ends_at IS NULL OR s.ends_at > now())";
  private static final String SELECT = """
      SELECT s.id, s.student_id, s.scope, s.reason, s.suspended_by, s.created_at, s.ends_at, s.lifted_at, s.lifted_by,
        (%s) AS active
      FROM suspension s
      """.formatted(ACTIVE);

  private final JdbcClient jdbcClient;

  // 탈퇴해 없는 회원이면 false다
  public boolean canUseService(UUID memberId) {
    return jdbcClient.sql("""
            SELECT EXISTS (SELECT 1 FROM member m WHERE m.id = :memberId AND NOT EXISTS (
            SELECT 1 FROM suspension s WHERE s.student_id = m.student_id AND s.scope = 'SERVICE' AND %s))""".formatted(ACTIVE))
        .param("memberId", memberId)
        .query(Boolean.class)
        .single();
  }

  public boolean isServiceSuspended(String studentId) {
    return jdbcClient.sql("""
            SELECT EXISTS (SELECT 1 FROM suspension s
            WHERE s.student_id = :studentId AND s.scope = 'SERVICE' AND %s)""".formatted(ACTIVE))
        .param("studentId", studentId)
        .query(Boolean.class)
        .single();
  }

  public boolean isExamSuspended(UUID memberId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM suspension s JOIN member m ON m.student_id = s.student_id "
            + "WHERE m.id = :memberId AND s.scope = 'EXAM' AND " + ACTIVE + ")")
        .param("memberId", memberId)
        .query(Boolean.class)
        .single();
  }

  public Optional<SuspensionResponse> findCommunitySuspension(UUID memberId) {
    return jdbcClient.sql(SELECT + "JOIN member m ON m.student_id = s.student_id "
            + "WHERE m.id = :memberId AND s.scope = 'COMMUNITY' AND " + ACTIVE)
        .param("memberId", memberId)
        .query(SuspensionResponse.class)
        .optional();
  }

  public Optional<SuspensionResponse> findById(long id) {
    return jdbcClient.sql(SELECT + "WHERE s.id = :id").param("id", id).query(SuspensionResponse.class).optional();
  }

  public List<SuspensionResponse> findByStudentId(String studentId) {
    return jdbcClient.sql(SELECT + "WHERE s.student_id = :studentId ORDER BY s.created_at DESC")
        .param("studentId", studentId)
        .query(SuspensionResponse.class)
        .list();
  }

  public Page<SuspensionResponse> findActive(Pageable pageable) {
    List<SuspensionResponse> found = jdbcClient.sql(
            SELECT + "WHERE " + ACTIVE + " ORDER BY s.created_at DESC, s.id DESC LIMIT :size OFFSET :offset")
        .param("size", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(SuspensionResponse.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*) FROM suspension s WHERE " + ACTIVE).query(Long.class).single();
    return new PageImpl<>(found, pageable, total);
  }

  public void insert(String studentId, SuspensionScope scope, String reason, String admin, Instant endsAt) {
    jdbcClient.sql("""
            INSERT INTO suspension (student_id, scope, reason, suspended_by, ends_at)
            VALUES (:studentId, :scope, :reason, :admin, :endsAt)""")
        .param("studentId", studentId)
        .param("scope", scope.name())
        .param("reason", reason)
        .param("admin", admin)
        .param("endsAt", endsAt == null ? null : OffsetDateTime.ofInstant(endsAt, ZoneOffset.UTC),
            Types.TIMESTAMP_WITH_TIMEZONE)
        .update();
  }

  // 같은 범위의 정지는 하나만 걸려 있게 새로 걸기 전에 앞의 것을 푼다
  public void liftActive(String studentId, SuspensionScope scope, String admin) {
    jdbcClient.sql("UPDATE suspension s SET lifted_at = now(), lifted_by = :admin "
            + "WHERE s.student_id = :studentId AND s.scope = :scope AND " + ACTIVE)
        .param("admin", admin)
        .param("studentId", studentId)
        .param("scope", scope.name())
        .update();
  }
}
