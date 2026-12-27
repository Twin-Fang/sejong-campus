package com.twinfang.sejongcampus.community.infrastructure.repository;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 글과 댓글을 같은 방법으로 신고, 차단, 숨김 처리할 때 쓴다
@Repository
@RequiredArgsConstructor
public class CommunityTargetRepository {

  private final JdbcClient jdbcClient;

  public record Author(UUID memberId, AuthorDisplay display) {
  }

  /** 글이나 댓글을 쓴 학생과 그 글의 제목. service는 관리 기록의 이름에 쓰는 GATHER나 MARKET이고, 다른 글과 댓글이면 null이다 */
  public record Written(String studentId, String title, String service) {
  }

  public Optional<Author> findVisibleAuthor(CommunityTarget target, UUID id, UUID viewerId) {
    String sql = switch (target) {
      case POST -> "SELECT p.member_id, p.author_display FROM community_post p WHERE p.id = :id AND " + CommunityVisibility.POST;
      case COMMENT -> "SELECT c.member_id, c.author_display FROM community_comment c JOIN community_post p ON p.id = c.post_id"
          + " WHERE c.id = :id AND " + CommunityVisibility.COMMENT + " AND " + CommunityVisibility.POST;
    };
    return jdbcClient.sql(sql)
        .param("id", id)
        .param("viewerId", viewerId)
        .query((rs, row) -> new Author(rs.getObject("member_id", UUID.class), AuthorDisplay.valueOf(rs.getString("author_display"))))
        .optional();
  }

  // 지운 글과 댓글에 온 신고도 처리할 수 있게 지운 것도 찾는다
  public Optional<Written> findWritten(CommunityTarget target, UUID id) {
    String sql = switch (target) {
      case POST -> "SELECT m.student_id, p.title, CASE WHEN EXISTS (SELECT 1 FROM gathering g WHERE g.post_id = p.id) THEN 'GATHER'"
          + " WHEN EXISTS (SELECT 1 FROM market_item i WHERE i.post_id = p.id) THEN 'MARKET' END AS service"
          + " FROM community_post p JOIN member m ON m.id = p.member_id WHERE p.id = :id";
      case COMMENT -> "SELECT m.student_id, p.title, NULL AS service FROM community_comment c"
          + " JOIN community_post p ON p.id = c.post_id JOIN member m ON m.id = c.member_id"
          + " WHERE c.id = :id";
    };
    return jdbcClient.sql(sql).param("id", id).query(Written.class).optional();
  }

  public void setHidden(CommunityTarget target, UUID id, boolean hidden) {
    String table = target == CommunityTarget.POST ? "community_post" : "community_comment";
    jdbcClient.sql("UPDATE " + table + " SET hidden = :hidden WHERE id = :id")
        .param("hidden", hidden)
        .param("id", id)
        .update();
  }
}
