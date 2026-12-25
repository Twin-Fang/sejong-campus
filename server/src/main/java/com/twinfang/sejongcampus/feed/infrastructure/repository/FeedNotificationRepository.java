package com.twinfang.sejongcampus.feed.infrastructure.repository;

import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 피드 알림에 적을 이름과 받을 학생을 저장한 뒤에 찾는다 */
@Repository
@RequiredArgsConstructor
public class FeedNotificationRepository {

  private final JdbcClient jdbcClient;

  /** 가장 최근에 좋아한 학생의 이름과 좋아한 학생의 수 */
  public record Likes(String latestName, int count) {
  }

  /** parentAuthorId는 답글일 때만 있다 */
  public record WrittenComment(UUID postId, UUID postAuthorId, UUID authorId, String authorName, UUID parentAuthorId) {
  }

  /** 글을 올린 학생이 볼 수 있는 학생의 좋아요만 센다. 하나도 없으면 비어 있다 */
  public Optional<Likes> findLikes(UUID postId, UUID postAuthorId) {
    return jdbcClient.sql("SELECT m.name AS latest_name, count(*) OVER () AS count FROM feed_post_like l JOIN member m ON m.id = l.member_id"
            + " WHERE l.post_id = :postId AND m.id <> :viewerId AND " + FeedVisibility.MEMBER + " ORDER BY l.created_at DESC, m.id LIMIT 1")
        .param("postId", postId)
        .param("viewerId", postAuthorId)
        .query(Likes.class)
        .optional();
  }

  public Optional<WrittenComment> findComment(UUID commentId) {
    return jdbcClient.sql("""
            SELECT p.id AS post_id, p.member_id AS post_author_id, m.id AS author_id, m.name AS author_name, parent.member_id AS parent_author_id
            FROM feed_comment c JOIN feed_post p ON p.id = c.post_id JOIN member m ON m.id = c.member_id
            LEFT JOIN feed_comment parent ON parent.id = c.parent_id WHERE c.id = :commentId""")
        .param("commentId", commentId)
        .query(WrittenComment.class)
        .optional();
  }
}
