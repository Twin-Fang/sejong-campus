package com.twinfang.sejongcampus.mission.infrastructure.repository;

import java.time.OffsetDateTime;
import java.util.HashSet;
import java.util.Set;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 받은 기록과, 미션을 끝냈는지 이미 있는 기록에서 확인하는 조회
@Repository
@RequiredArgsConstructor
public class MissionRepository {

  private final JdbcClient jdbcClient;

  public Set<String> findClaimedKeys(String studentHash) {
    return new HashSet<>(jdbcClient.sql("SELECT claim_key FROM mission_claim WHERE student_hash = :studentHash")
        .param("studentHash", studentHash)
        .query(String.class)
        .list());
  }

  // 이미 받았으면 false다
  public boolean recordClaim(String studentHash, String claimKey, int amount, UUID eventId) {
    return jdbcClient.sql("""
            INSERT INTO mission_claim (student_hash, claim_key, amount, event_id)
            VALUES (:studentHash, :claimKey, :amount, CAST(:eventId AS uuid)) ON CONFLICT DO NOTHING""")
        .param("studentHash", studentHash)
        .param("claimKey", claimKey)
        .param("amount", amount)
        .param("eventId", eventId == null ? null : eventId.toString())
        .update() == 1;
  }

  public boolean askedSince(UUID memberId, OffsetDateTime since) {
    return exists("SELECT 1 FROM question_history WHERE member_id = :memberId AND created_at >= :since", memberId, since);
  }

  public boolean savedSince(UUID memberId, OffsetDateTime since) {
    return exists("SELECT 1 FROM saved_notice WHERE member_id = :memberId AND saved_at >= :since", memberId, since);
  }

  public boolean hasTimetable(UUID memberId) {
    return exists("SELECT 1 FROM timetable WHERE member_id = :memberId AND jsonb_array_length(lecture_keys) > 0", memberId);
  }

  public boolean hasReview(UUID memberId) {
    return exists("SELECT 1 FROM course_review WHERE member_id = :memberId AND deleted_at IS NULL", memberId);
  }

  private boolean exists(String query, UUID memberId) {
    return jdbcClient.sql("SELECT EXISTS (" + query + ")").param("memberId", memberId).query(Boolean.class).single();
  }

  private boolean exists(String query, UUID memberId, OffsetDateTime since) {
    return jdbcClient.sql("SELECT EXISTS (" + query + ")")
        .param("memberId", memberId)
        .param("since", since)
        .query(Boolean.class)
        .single();
  }
}
