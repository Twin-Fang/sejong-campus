package com.twinfang.sejongcampus.study.infrastructure.repository;

import com.twinfang.sejongcampus.member.core.AdmissionYear;
import com.twinfang.sejongcampus.member.core.Avatar;
import com.twinfang.sejongcampus.study.application.dto.response.StudyRankingResponse.Entry;
import com.twinfang.sejongcampus.study.core.StudyRankingScope;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class StudyRankingRepository {

  private final JdbcClient jdbcClient;

  public record Participation(boolean joined, boolean excluded, Instant now) {
  }

  /** position은 시간이 같은 학생도 하나씩 센 자리다 */
  public record Ranked(long position, Entry entry) {
  }

  public Participation findParticipation(UUID memberId) {
    return jdbcClient.sql("""
            SELECT r.joined_at IS NOT NULL AS joined, r.excluded_at IS NOT NULL AS excluded, now() AS now
            FROM (SELECT 1) one LEFT JOIN study_ranking_member r ON r.member_id = :memberId""")
        .param("memberId", memberId).query(Participation.class).single();
  }

  public void join(UUID memberId) {
    jdbcClient.sql("""
            INSERT INTO study_ranking_member (member_id, joined_at) VALUES (:memberId, now())
            ON CONFLICT (member_id) DO UPDATE SET joined_at = coalesce(study_ranking_member.joined_at, now())""")
        .param("memberId", memberId).update();
  }

  public void leave(UUID memberId) {
    jdbcClient.sql("UPDATE study_ranking_member SET joined_at = NULL WHERE member_id = :memberId").param("memberId", memberId).update();
  }

  /** 상위 limit명과 나를 순위대로 준다 */
  public List<Ranked> findRanking(UUID viewerId, StudyRankingScope scope, Instant from, int limit) {
    String inScope = switch (scope) {
      case FRIEND -> """
           AND (m.id = :viewerId OR EXISTS (SELECT 1 FROM friendship f WHERE f.status = 'ACCEPTED'
             AND ((f.requester_id = :viewerId AND f.addressee_id = m.id) OR (f.addressee_id = :viewerId AND f.requester_id = m.id))))""";
      case MAJOR -> " AND m.major = (SELECT v.major FROM member v WHERE v.id = :viewerId)";
      case ALL -> "";
    };
    return jdbcClient.sql("WITH total AS (SELECT s.member_id, " + StudySql.sumSince(":from") + """
             AS seconds FROM study_session s JOIN study_ranking_member r ON r.member_id = s.member_id JOIN member m ON m.id = s.member_id
              WHERE r.joined_at IS NOT NULL AND r.excluded_at IS NULL AND s.removed_at IS NULL AND (s.ended_at IS NULL OR s.ended_at > :from)
            """ + inScope + """
             GROUP BY s.member_id),
            ranked AS (SELECT t.*, rank() OVER (ORDER BY t.seconds DESC) AS rank, row_number() OVER (ORDER BY t.seconds DESC, t.member_id) AS position
              FROM total t WHERE t.seconds > 0)
            SELECT k.*, m.name, m.student_id, m.major, m.avatar, m.photo_url FROM ranked k JOIN member m ON m.id = k.member_id
            WHERE k.position <= :limit OR k.member_id = :viewerId ORDER BY k.position""")
        .param("viewerId", viewerId).param("from", Timestamp.from(from)).param("limit", limit)
        .query((rs, row) -> new Ranked(rs.getLong("position"), new Entry(rs.getInt("rank"), rs.getString("name"),
            AdmissionYear.of(rs.getString("student_id")), rs.getString("major"), Avatar.valueOf(rs.getString("avatar")), rs.getString("photo_url"),
            rs.getObject("member_id", UUID.class).equals(viewerId), rs.getLong("seconds"))))
        .list();
  }
}
