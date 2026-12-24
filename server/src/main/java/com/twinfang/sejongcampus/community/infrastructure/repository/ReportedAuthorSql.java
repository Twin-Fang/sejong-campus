package com.twinfang.sejongcampus.community.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Author;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.UUID;

/** 신고된 것을 쓴 회원 m과 커뮤니티 이용 제한. 커뮤니티와 채팅의 신고가 함께 쓴다. author_display는 부르는 쪽이 고른다 */
public final class ReportedAuthorSql {

  public static final String COLUMNS = """
      m.student_id, m.name AS member_name, m.major,
        m.id AS author_id, suspended.id IS NOT NULL AS suspended, suspended.ends_at,
        (SELECT count(*) FROM suspension s WHERE s.student_id = m.student_id
          AND (s.lifted_at IS NOT NULL OR s.ends_at <= now())) AS past_suspensions
      """;
  public static final String JOIN_SUSPENSION = """
      LEFT JOIN suspension suspended ON suspended.student_id = m.student_id AND suspended.scope = 'COMMUNITY'
        AND suspended.lifted_at IS NULL AND (suspended.ends_at IS NULL OR suspended.ends_at > now())
      """;

  private ReportedAuthorSql() {
  }

  public static Author read(ResultSet rs) throws SQLException {
    Timestamp endsAt = rs.getTimestamp("ends_at");
    return new Author(rs.getObject("author_id", UUID.class), rs.getString("student_id"), rs.getString("member_name"), rs.getString("major"),
        AuthorDisplay.valueOf(rs.getString("author_display")), rs.getBoolean("suspended"),
        endsAt == null ? null : endsAt.toInstant(), rs.getInt("past_suspensions"));
  }
}
