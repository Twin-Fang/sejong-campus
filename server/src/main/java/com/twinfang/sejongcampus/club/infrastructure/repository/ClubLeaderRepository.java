package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.application.dto.response.ClubAudienceResponse;
import java.sql.Array;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 동아리의 회장과 부회장 */
@Repository
@RequiredArgsConstructor
public class ClubLeaderRepository {

  /** 회장단 l이 안내나 채팅방 t를 볼 수 있는지 */
  static final String REACHED = "(t.club_ids IS NULL OR l.club_id = ANY (t.club_ids)) AND (NOT t.president_only OR l.grade = 'PRESIDENT')";
  /** t를 볼 동아리의 이름. 모든 동아리면 null이다 */
  static final String CLUBS = "CASE WHEN t.club_ids IS NOT NULL THEN ARRAY(SELECT c.name::text FROM club c WHERE c.id = ANY (t.club_ids) ORDER BY c.name) END AS clubs";
  /** l이 맡은 동아리와 권한. member_id로 묶은 뒤에 쓴다 */
  static final String POSITIONS = "string_agg(c.name || CASE l.grade WHEN 'PRESIDENT' THEN ' 회장' ELSE ' 부회장' END, ', ' ORDER BY c.name)";

  private final JdbcClient jdbcClient;

  /** 회장단이 바뀌는 일과 겹치지 않게 잠근다. clubIds가 null이면 모든 동아리다. 찾은 동아리 수를 준다 */
  public int lock(List<UUID> clubIds) {
    return jdbcClient.sql("""
            SELECT id FROM club WHERE CAST(:clubIds AS uuid[]) IS NULL OR id = ANY (CAST(:clubIds AS uuid[]))
            ORDER BY id FOR NO KEY UPDATE""")
        .param("clubIds", toArray(clubIds))
        .query(UUID.class).list().size();
  }

  public ClubAudienceResponse count(boolean presidentOnly, List<UUID> clubIds) {
    return jdbcClient.sql("""
            SELECT count(DISTINCT l.club_id) AS club_count, count(DISTINCT c.id) - count(DISTINCT l.club_id) AS empty_club_count,
              count(DISTINCT l.member_id) AS member_count
            FROM club c LEFT JOIN club_leader l ON l.club_id = c.id AND (NOT :presidentOnly OR l.grade = 'PRESIDENT')
            WHERE CAST(:clubIds AS uuid[]) IS NULL OR c.id = ANY (CAST(:clubIds AS uuid[]))""")
        .param("presidentOnly", presidentOnly).param("clubIds", toArray(clubIds))
        .query(ClubAudienceResponse.class).single();
  }

  static String toArray(List<UUID> clubIds) {
    return clubIds == null ? null : clubIds.stream().map(UUID::toString).collect(Collectors.joining(",", "{", "}"));
  }

  static List<String> toClubs(ResultSet rs) throws SQLException {
    Array clubs = rs.getArray("clubs");
    return clubs == null ? null : List.of((String[]) clubs.getArray());
  }
}
