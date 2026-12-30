package com.twinfang.sejongcampus.study.infrastructure.repository;

import com.twinfang.sejongcampus.member.core.AdmissionYear;
import com.twinfang.sejongcampus.member.core.Avatar;
import com.twinfang.sejongcampus.study.application.dto.response.StudyGroupRankingResponse.Group;
import com.twinfang.sejongcampus.study.application.dto.response.StudyRankingResponse.Entry;
import com.twinfang.sejongcampus.study.core.StudyGroupBy;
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

  public record Participation(boolean joined, boolean excluded, Instant now, String major, String grade) {
  }

  /** position은 시간이 같은 학생도 하나씩 센 자리다 */
  public record Ranked(long position, Entry entry) {
  }

  public Participation findParticipation(UUID memberId) {
    return jdbcClient.sql("SELECT r.joined_at IS NOT NULL AS joined, r.excluded_at IS NOT NULL AS excluded, now() AS now, "
            + groupName(StudyGroupBy.MAJOR, "m") + " AS major, " + groupName(StudyGroupBy.GRADE, "m") + " AS grade "
            + "FROM member m LEFT JOIN study_ranking_member r ON r.member_id = m.id WHERE m.id = :memberId")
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
      case MAJOR -> " AND " + isMine(StudyGroupBy.MAJOR);
      case GRADE -> " AND " + isMine(StudyGroupBy.GRADE);
      case ALL -> "";
    };
    return jdbcClient.sql("WITH total AS (" + studied(inScope) + """
            ), ranked AS (SELECT t.*, rank() OVER (ORDER BY t.seconds DESC) AS rank, row_number() OVER (ORDER BY t.seconds DESC, t.member_id) AS position
              FROM total t)
            SELECT k.*, m.name, m.student_id, m.major, m.avatar, m.photo_url FROM ranked k JOIN member m ON m.id = k.member_id
            WHERE k.position <= :limit OR k.member_id = :viewerId ORDER BY k.position""")
        .param("viewerId", viewerId).param("from", Timestamp.from(from)).param("limit", limit)
        .query((rs, row) -> new Ranked(rs.getLong("position"), new Entry(rs.getInt("rank"), rs.getString("name"),
            AdmissionYear.of(rs.getString("student_id")), rs.getString("major"), Avatar.valueOf(rs.getString("avatar")), rs.getString("photo_url"),
            rs.getObject("member_id", UUID.class).equals(viewerId), rs.getLong("seconds"))))
        .list();
  }

  /** 공부한 학생이 requiredCount명 이상인 묶음을 순위대로 주고, 모자라면 내 묶음만 rank 없이 뒤에 준다 */
  public List<Group> findGroupRanking(UUID viewerId, StudyGroupBy by, Instant from, int requiredCount) {
    return jdbcClient.sql("WITH total AS (" + studied("") + "), grouped AS (SELECT " + groupName(by, "m") + """
             AS name, floor(avg(t.seconds))::bigint AS average_seconds, count(*) AS student_count, coalesce(bool_or(%s), FALSE) AS mine
              FROM total t JOIN member m ON m.id = t.member_id GROUP BY 1)
            SELECT CASE WHEN g.student_count >= :requiredCount THEN rank() OVER (PARTITION BY g.student_count >= :requiredCount
              ORDER BY g.average_seconds DESC) END AS rank, g.* FROM grouped g
            WHERE g.name IS NOT NULL AND (g.student_count >= :requiredCount OR g.mine) ORDER BY rank, g.name""".formatted(isMine(by)))
        .param("viewerId", viewerId).param("from", Timestamp.from(from)).param("requiredCount", requiredCount).query(Group.class).list();
  }

  /** 그 시각부터 1초라도 공부한 참여 학생마다의 초. 관리자가 뺀 학생과 지운 기록은 넣지 않는다 */
  private static String studied(String condition) {
    String seconds = StudySql.sumSince(":from");
    return "SELECT s.member_id, " + seconds + """
             AS seconds FROM study_session s JOIN study_ranking_member r ON r.member_id = s.member_id JOIN member m ON m.id = s.member_id
              WHERE r.joined_at IS NOT NULL AND r.excluded_at IS NULL AND s.removed_at IS NULL AND (s.ended_at IS NULL OR s.ended_at > :from)
            """ + condition + " GROUP BY s.member_id HAVING " + seconds + " > 0";
  }

  /** 화면에 보일 묶음의 이름. 학교가 주지 않으면 빈 글자이고, 학년이 숫자 하나가 아니면 모르는 것으로 봐서 null이다 */
  private static String groupName(StudyGroupBy by, String member) {
    return switch (by) {
      case MAJOR -> "nullif(" + member + ".major, '')";
      case GRADE -> "CASE WHEN " + member + ".grade ~ '^[1-9]$' THEN " + member + ".grade || '학년' END";
    };
  }

  private static String isMine(StudyGroupBy by) {
    return groupName(by, "m") + " = (SELECT " + groupName(by, "v") + " FROM member v WHERE v.id = :viewerId)";
  }
}
