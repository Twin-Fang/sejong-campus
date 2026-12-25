package com.twinfang.sejongcampus.feed.infrastructure.repository;

import com.twinfang.sejongcampus.feed.core.FeedTarget;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 글, 댓글, 스토리를 같은 방법으로 확인하고 처리할 때 쓴다 */
@Repository
@RequiredArgsConstructor
public class FeedTargetRepository {

  private final JdbcClient jdbcClient;

  /** 올린 학생의 학번과 관리자 기록에 남길 글 */
  public record Written(String studentId, String content) {
  }

  /** 볼 수 있으면 올린 학생의 id를 준다. 댓글은 그 글도 볼 수 있어야 한다 */
  public Optional<UUID> findVisibleAuthor(FeedTarget target, UUID id, UUID viewerId) {
    String from = switch (target) {
      case FEED_POST -> "feed_post p JOIN member m ON m.id = p.member_id WHERE p.id = :id AND " + FeedVisibility.POST;
      case STORY -> "story s JOIN member m ON m.id = s.member_id WHERE s.id = :id AND " + FeedVisibility.STORY;
      case FEED_COMMENT -> "feed_comment c JOIN member m ON m.id = c.member_id WHERE c.id = :id AND " + FeedVisibility.COMMENT
          + " AND EXISTS (SELECT 1 FROM feed_post p JOIN member m ON m.id = p.member_id WHERE p.id = c.post_id AND " + FeedVisibility.POST + ")";
    };
    return jdbcClient.sql("SELECT m.id FROM " + from)
        .param("id", id)
        .param("viewerId", viewerId)
        .query(UUID.class)
        .optional();
  }

  /** 지웠거나 시간이 지난 것도 찾는다 */
  public Optional<Written> findWritten(FeedTarget target, UUID id) {
    return jdbcClient.sql("SELECT m.student_id, t.content FROM " + target.getTable() + " t JOIN member m ON m.id = t.member_id WHERE t.id = :id")
        .param("id", id)
        .query(Written.class)
        .optional();
  }

  public void setHidden(FeedTarget target, UUID id, boolean hidden) {
    jdbcClient.sql("UPDATE " + target.getTable() + " SET hidden = :hidden WHERE id = :id")
        .param("hidden", hidden)
        .param("id", id)
        .update();
  }

  public void delete(FeedTarget target, UUID id) {
    jdbcClient.sql("UPDATE " + target.getTable() + " SET deleted_at = coalesce(deleted_at, now()) WHERE id = :id")
        .param("id", id)
        .update();
  }
}
