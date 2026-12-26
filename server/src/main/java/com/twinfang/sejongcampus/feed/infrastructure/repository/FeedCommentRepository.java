package com.twinfang.sejongcampus.feed.infrastructure.repository;

import com.twinfang.sejongcampus.feed.application.dto.response.FeedCommentResponse;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class FeedCommentRepository {

  private final JdbcClient jdbcClient;
  private final FeedAuthorSql authorSql;

  public record CommentRow(UUID parentId, FeedCommentResponse comment) {
  }

  /** 지웠거나 볼 수 없는 댓글은 남은 답글이 있을 때만 가져온다. 글을 볼 수 있는지는 부르는 쪽이 확인한다 */
  public List<CommentRow> findComments(UUID postId, UUID viewerId) {
    return jdbcClient.sql("""
            WITH comments AS (
              SELECT c.id, c.parent_id, c.content, c.created_at, (c.member_id = p.member_id OR c.account_id = p.account_id) AS post_author, %s AS visible, %s,
                (SELECT count(*) FROM feed_comment_like l WHERE l.comment_id = c.id) AS like_count,
                EXISTS (SELECT 1 FROM feed_comment_like l WHERE l.comment_id = c.id AND l.member_id = :viewerId) AS liked
              FROM feed_comment c JOIN feed_post p ON p.id = c.post_id %s
              WHERE c.post_id = :postId)
            SELECT * FROM comments c WHERE visible OR EXISTS (SELECT 1 FROM comments r WHERE r.parent_id = c.id AND r.visible)
            ORDER BY created_at, id""".formatted(FeedVisibility.COMMENT, FeedAuthorSql.columns("c"), FeedAuthorSql.join("c")))
        .param("viewerId", viewerId)
        .param("postId", postId)
        .query((rs, row) -> new CommentRow(rs.getObject("parent_id", UUID.class), toResponse(rs)))
        .list();
  }

  /** 답글은 한 단계만 있으므로 답글에는 답글을 달 수 없다 */
  public boolean isTopLevel(UUID id, UUID postId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM feed_comment WHERE id = :id AND post_id = :postId AND parent_id IS NULL)")
        .param("id", id)
        .param("postId", postId)
        .query(Boolean.class)
        .single();
  }

  public UUID create(UUID postId, FeedWriter writer, UUID parentId, String content) {
    return writer.bind(jdbcClient.sql("INSERT INTO feed_comment (post_id, parent_id, content, " + FeedWriter.COLUMNS + ") VALUES (:postId, CAST(:parentId AS uuid), :content, "
            + FeedWriter.VALUES + ") RETURNING id"))
        .param("postId", postId)
        .param("parentId", parentId)
        .param("content", content)
        .query(UUID.class)
        .single();
  }

  /**
   * 단체의 이름으로 댓글을 달 수 있는 글인지. 친구만 보는 글에 달면 글쓴이가 친구 가운데 누가 달았는지 짐작할 수 있고,
   * 단체를 차단한 학생의 글에 달면 그 학생만 보지 못한다
   */
  public boolean isOpenTo(UUID postId, UUID accountId) {
    return jdbcClient.sql("""
            SELECT EXISTS (SELECT 1 FROM feed_post p WHERE p.id = :postId AND p.audience = 'ALL'
              AND NOT EXISTS (SELECT 1 FROM official_block k WHERE k.account_id = :accountId AND k.member_id = p.member_id))""")
        .param("postId", postId).param("accountId", accountId)
        .query(Boolean.class)
        .single();
  }

  public void update(UUID id, String content) {
    jdbcClient.sql("UPDATE feed_comment SET content = :content WHERE id = :id").param("content", content).param("id", id).update();
  }

  /** 회원을 지운 뒤에 부른다. 회원이 지워지면 member_id가 비므로 탈퇴와 겹쳐 쓴 댓글도 빠지지 않는다 */
  public void clearWithdrawn() {
    jdbcClient.sql("UPDATE feed_comment SET content = '', deleted_at = coalesce(deleted_at, now()) WHERE member_id IS NULL AND account_id IS NULL AND content <> ''").update();
  }

  public void like(UUID id, UUID memberId) {
    jdbcClient.sql("INSERT INTO feed_comment_like (comment_id, member_id) VALUES (:id, :memberId) ON CONFLICT DO NOTHING")
        .param("id", id)
        .param("memberId", memberId)
        .update();
  }

  public void unlike(UUID id, UUID memberId) {
    jdbcClient.sql("DELETE FROM feed_comment_like WHERE comment_id = :id AND member_id = :memberId")
        .param("id", id)
        .param("memberId", memberId)
        .update();
  }

  private FeedCommentResponse toResponse(ResultSet rs) throws SQLException {
    UUID id = rs.getObject("id", UUID.class);
    Instant createdAt = rs.getTimestamp("created_at").toInstant();
    if (!rs.getBoolean("visible")) {
      return new FeedCommentResponse(id, null, false, null, true, false, false, 0, createdAt, List.of(), null);
    }
    return new FeedCommentResponse(id, authorSql.read(rs), rs.getBoolean("post_author"), rs.getString("content"), false, rs.getBoolean("mine"),
        rs.getBoolean("liked"), rs.getInt("like_count"), createdAt, List.of(), FeedAuthorSql.readUploader(rs));
  }
}
