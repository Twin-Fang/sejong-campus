package com.twinfang.sejongcampus.feed.infrastructure.repository;

import com.twinfang.sejongcampus.feed.application.dto.response.FeedMemberResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedPostResponse;
import com.twinfang.sejongcampus.feed.core.FeedAudience;
import com.twinfang.sejongcampus.feed.core.FeedCursor;
import com.twinfang.sejongcampus.feed.core.FeedRatio;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 목록마다 좋아요 수, 댓글 수, 올린 학생을 함께 읽어서 엔티티 없이 SQL로 읽고 쓴다 */
@Repository
@RequiredArgsConstructor
public class FeedPostRepository {

  private static final String COLUMNS = "p.id, p.content, p.ratio, p.audience, p.created_at, " + FeedMemberSql.COLUMNS + """
      , (SELECT count(*) FROM feed_post_like l WHERE l.post_id = p.id) AS like_count,
        EXISTS (SELECT 1 FROM feed_post_like l WHERE l.post_id = p.id AND l.member_id = :viewerId) AS liked,
        EXISTS (SELECT 1 FROM feed_save v WHERE v.post_id = p.id AND v.member_id = :viewerId) AS saved,
        (SELECT count(*) FROM feed_comment c JOIN member m ON m.id = c.member_id WHERE c.post_id = p.id AND
      """ + FeedVisibility.COMMENT + ") AS comment_count ";
  private static final String FROM_VISIBLE = " FROM feed_post p JOIN member m ON m.id = p.member_id WHERE " + FeedVisibility.POST;

  private final JdbcClient jdbcClient;

  /** cursor는 다음 글을 찾을 때 쓰는 이 글의 자리다 */
  public record Row(FeedPostResponse post, FeedCursor cursor) {
  }

  /** 새것부터. authorId가 있으면 그 학생이 올린 글만 준다 */
  public List<Row> findPosts(UUID viewerId, UUID authorId, FeedCursor before, int limit) {
    return find("p.created_at", FROM_VISIBLE + " AND (CAST(:authorId AS uuid) IS NULL OR p.member_id = :authorId)", viewerId, authorId, before, limit);
  }

  /** 저장한 글을 최근에 저장한 것부터 */
  public List<Row> findSaved(UUID viewerId, FeedCursor before, int limit) {
    return find("saved_at.created_at", " FROM feed_save saved_at JOIN feed_post p ON p.id = saved_at.post_id JOIN member m ON m.id = p.member_id"
        + " WHERE saved_at.member_id = :viewerId AND " + FeedVisibility.POST, viewerId, null, before, limit);
  }

  private List<Row> find(String orderedBy, String from, UUID viewerId, UUID authorId, FeedCursor before, int limit) {
    String after = before == null ? "" : " AND (%s, p.id) < (CAST(:at AS timestamptz), :id)".formatted(orderedBy);
    JdbcClient.StatementSpec sql = jdbcClient.sql("SELECT " + COLUMNS + ", " + orderedBy + " AS listed_at" + from + after
            + " ORDER BY " + orderedBy + " DESC, p.id DESC LIMIT :limit")
        .param("viewerId", viewerId)
        .param("limit", limit);
    if (from.contains(":authorId")) {
      sql = sql.param("authorId", authorId);
    }
    if (before != null) {
      sql = sql.param("at", Timestamp.from(before.at())).param("id", before.id());
    }
    return sql.query((rs, row) -> new Row(toResponse(rs, viewerId),
        new FeedCursor(rs.getTimestamp("listed_at").toInstant(), rs.getObject("id", UUID.class)))).list();
  }

  public Optional<FeedPostResponse> findPost(UUID id, UUID viewerId) {
    return jdbcClient.sql("SELECT " + COLUMNS + FROM_VISIBLE + " AND p.id = :id")
        .param("viewerId", viewerId)
        .param("id", id)
        .query((rs, row) -> toResponse(rs, viewerId))
        .optional();
  }

  public int count(UUID authorId, UUID viewerId) {
    return jdbcClient.sql("SELECT count(*)" + FROM_VISIBLE + " AND p.member_id = :authorId")
        .param("viewerId", viewerId)
        .param("authorId", authorId)
        .query(Integer.class)
        .single();
  }

  public UUID create(UUID memberId, String content, FeedRatio ratio, FeedAudience audience) {
    return jdbcClient.sql("INSERT INTO feed_post (member_id, content, ratio, audience) VALUES (:memberId, :content, :ratio, :audience) RETURNING id")
        .param("memberId", memberId)
        .param("content", content)
        .param("ratio", ratio.name())
        .param("audience", audience.name())
        .query(UUID.class)
        .single();
  }

  public void update(UUID id, String content, FeedAudience audience) {
    jdbcClient.sql("UPDATE feed_post SET content = :content, audience = :audience WHERE id = :id")
        .param("content", content)
        .param("audience", audience.name())
        .param("id", id)
        .update();
  }

  /** 새로 누른 좋아요일 때만 true다 */
  public boolean like(UUID id, UUID memberId) {
    return add("feed_post_like", id, memberId);
  }

  public void unlike(UUID id, UUID memberId) {
    remove("feed_post_like", id, memberId);
  }

  public void save(UUID id, UUID memberId) {
    add("feed_save", id, memberId);
  }

  public void unsave(UUID id, UUID memberId) {
    remove("feed_save", id, memberId);
  }

  private boolean add(String table, UUID id, UUID memberId) {
    return jdbcClient.sql("INSERT INTO " + table + " (post_id, member_id) VALUES (:id, :memberId) ON CONFLICT DO NOTHING")
        .param("id", id)
        .param("memberId", memberId)
        .update() > 0;
  }

  private void remove(String table, UUID id, UUID memberId) {
    jdbcClient.sql("DELETE FROM " + table + " WHERE post_id = :id AND member_id = :memberId")
        .param("id", id)
        .param("memberId", memberId)
        .update();
  }

  private FeedPostResponse toResponse(ResultSet rs, UUID viewerId) throws SQLException {
    FeedMemberResponse author = FeedMemberSql.read(rs);
    return new FeedPostResponse(rs.getObject("id", UUID.class), author, rs.getString("content"), FeedRatio.valueOf(rs.getString("ratio")),
        FeedAudience.valueOf(rs.getString("audience")), List.of(), author.memberId().equals(viewerId), rs.getBoolean("liked"), rs.getBoolean("saved"),
        rs.getInt("like_count"), rs.getInt("comment_count"), rs.getTimestamp("created_at").toInstant());
  }
}
