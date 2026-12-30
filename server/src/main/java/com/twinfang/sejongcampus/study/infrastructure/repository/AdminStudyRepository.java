package com.twinfang.sejongcampus.study.infrastructure.repository;

import static com.twinfang.sejongcampus.study.infrastructure.repository.StudySql.COUNTED_UNTIL;
import static com.twinfang.sejongcampus.study.infrastructure.repository.StudySql.ENDED_AT;
import static com.twinfang.sejongcampus.study.infrastructure.repository.StudySql.END_REASON;
import static com.twinfang.sejongcampus.study.infrastructure.repository.StudySql.RUNNING;

import com.twinfang.sejongcampus.study.application.dto.response.AdminStudyMemberResponse;
import com.twinfang.sejongcampus.study.application.dto.response.AdminStudySessionResponse;
import java.time.Instant;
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
public class AdminStudyRepository {

  private static final String MEMBERS = """
      FROM member m LEFT JOIN study_ranking_member r ON r.member_id = m.id
      WHERE (r.member_id IS NOT NULL OR EXISTS (SELECT 1 FROM study_session x WHERE x.member_id = m.id))
        AND (:query = '' OR starts_with(m.student_id, :query) OR starts_with(m.name, :query))
        AND (NOT :excludedOnly OR r.excluded_at IS NOT NULL)
      """;

  // 뺀 까닭은 관리 기록에만 있다
  private static final String EXCLUDED_REASON = """
      CASE WHEN p.excluded THEN (SELECT a.detail FROM admin_action a WHERE a.student_id = p.student_id AND a.type = 'STUDY_EXCLUDE'
        ORDER BY a.id DESC LIMIT 1) END AS excluded_reason""";

  private final JdbcClient jdbcClient;

  public record Target(String studentId, Instant startedAt) {
  }

  /** query는 학번이나 이름의 앞부분이다. 최근에 공부한 학생부터 준다 */
  public Page<AdminStudyMemberResponse> findMembers(String query, boolean excludedOnly, Pageable pageable) {
    List<AdminStudyMemberResponse> found = jdbcClient.sql("SELECT p.*, t.*, " + EXCLUDED_REASON + " FROM (SELECT m.id AS member_id, m.student_id, m.name, m.major, "
            + "r.joined_at IS NOT NULL AS joined, r.excluded_at IS NOT NULL AS excluded, r.excluded_at " + MEMBERS + ") p CROSS JOIN LATERAL (SELECT "
            + "coalesce(bool_or(" + RUNNING + "), FALSE) AS running, count(*) AS session_count, " + StudySql.sumSince("s.started_at")
            + " AS total_seconds, max(s.started_at) AS last_started_at FROM study_session s WHERE s.member_id = p.member_id AND s.removed_at IS NULL) t "
            + "ORDER BY t.last_started_at DESC NULLS LAST, p.member_id LIMIT :size OFFSET :offset")
        .param("query", query).param("excludedOnly", excludedOnly).param("size", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query(AdminStudyMemberResponse.class).list();
    return new PageImpl<>(found, pageable, jdbcClient.sql("SELECT count(*) " + MEMBERS)
        .param("query", query).param("excludedOnly", excludedOnly).query(Long.class).single());
  }

  public Page<AdminStudySessionResponse> findSessions(UUID memberId, Pageable pageable) {
    List<AdminStudySessionResponse> found = jdbcClient.sql("SELECT s.id, s.started_at, " + ENDED_AT + " AS ended_at, floor(extract(epoch FROM "
            + COUNTED_UNTIL + " - s.started_at))::bigint AS seconds, " + END_REASON + " AS end_reason, s.removed_at FROM study_session s WHERE s.member_id = :memberId "
            + "ORDER BY s.started_at DESC, s.id LIMIT :size OFFSET :offset")
        .param("memberId", memberId).param("size", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query(AdminStudySessionResponse.class).list();
    return new PageImpl<>(found, pageable,
        jdbcClient.sql("SELECT count(*) FROM study_session WHERE member_id = :memberId").param("memberId", memberId).query(Long.class).single());
  }

  public Optional<Target> findSession(UUID id) {
    return jdbcClient.sql("SELECT m.student_id, s.started_at FROM study_session s JOIN member m ON m.id = s.member_id WHERE s.id = :id")
        .param("id", id).query(Target.class).optional();
  }

  public Optional<String> findStudentId(UUID memberId) {
    return jdbcClient.sql("SELECT student_id FROM member WHERE id = :memberId").param("memberId", memberId).query(String.class).optional();
  }

  /** 이미 그 상태면 false다 */
  public boolean changeRemoved(UUID id, boolean removed) {
    return jdbcClient.sql("UPDATE study_session SET removed_at = CASE WHEN :removed THEN now() END WHERE id = :id AND (removed_at IS NOT NULL) <> :removed")
        .param("id", id).param("removed", removed).update() == 1;
  }

  /** 이미 그 상태면 false다. 아직 순위에 참여하지 않은 학생도 미리 뺄 수 있다 */
  public boolean exclude(UUID memberId) {
    return jdbcClient.sql("""
            INSERT INTO study_ranking_member (member_id, excluded_at) VALUES (:memberId, now())
            ON CONFLICT (member_id) DO UPDATE SET excluded_at = now() WHERE study_ranking_member.excluded_at IS NULL""")
        .param("memberId", memberId).update() == 1;
  }

  public boolean include(UUID memberId) {
    return jdbcClient.sql("UPDATE study_ranking_member SET excluded_at = NULL WHERE member_id = :memberId AND excluded_at IS NOT NULL")
        .param("memberId", memberId).update() == 1;
  }
}
