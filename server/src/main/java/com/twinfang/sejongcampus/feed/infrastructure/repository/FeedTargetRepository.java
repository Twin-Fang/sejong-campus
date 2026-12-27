package com.twinfang.sejongcampus.feed.infrastructure.repository;

import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialSql;
import java.sql.Types;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 글, 댓글, 스토리, 질문의 답을 같은 방법으로 확인하고 처리할 때 쓴다 */
@Repository
@RequiredArgsConstructor
public class FeedTargetRepository {

  private final JdbcClient jdbcClient;

  /** 올린 학생의 학번과 관리자 기록에 남길 글. 단체로 올렸으면 accountId가 있고, 실제로 올린 학생이 탈퇴했으면 studentId가 빈 글자다 */
  public record Written(String studentId, String content, UUID accountId) {
  }

  /** 올린 학생이나 단체. mine은 보는 학생이 올렸거나 맡은 단체가 올린 것인지다 */
  public record Author(UUID memberId, UUID accountId, boolean mine) {
  }

  /** 볼 수 있으면 올린 쪽을 준다. 댓글은 그 글도 볼 수 있어야 하고, 질문의 답은 스토리를 올린 쪽만 본다 */
  public Optional<Author> findVisibleAuthor(FeedTarget target, UUID id, UUID viewerId) {
    String from = switch (target) {
      case FEED_POST -> "feed_post p" + FeedAuthorSql.join("p") + "WHERE p.id = :id AND " + FeedVisibility.POST;
      case STORY -> "story s" + FeedAuthorSql.join("s") + "WHERE s.id = :id AND " + FeedVisibility.STORY;
      case FEED_COMMENT -> "feed_comment c" + FeedAuthorSql.join("c") + "WHERE c.id = :id AND " + FeedVisibility.COMMENT
          + " AND EXISTS (SELECT 1 FROM feed_post p" + FeedAuthorSql.join("p") + "WHERE p.id = c.post_id AND " + FeedVisibility.POST + ")";
      case STORY_ANSWER -> "story_sticker_answer r JOIN member m ON m.id = r.member_id LEFT JOIN official_account a ON FALSE WHERE r.id = :id AND "
          + StoryStickerRepository.ANSWER + " AND EXISTS (SELECT 1 FROM story_sticker k JOIN story s ON s.id = k.story_id" + FeedAuthorSql.join("s")
          + "WHERE k.id = r.sticker_id AND " + FeedVisibility.STORY + " AND (coalesce(m.id = :viewerId, FALSE) OR " + OfficialSql.OPERATED + "))";
    };
    return jdbcClient.sql("SELECT m.id AS member_id, a.id AS account_id, coalesce(m.id = :viewerId, FALSE) OR " + OfficialSql.OPERATED + " AS mine FROM " + from)
        .param("id", id)
        .param("viewerId", viewerId)
        .query(Author.class)
        .optional();
  }

  /** 지웠거나 시간이 지난 것도 찾는다 */
  public Optional<Written> findWritten(FeedTarget target, UUID id) {
    return jdbcClient.sql("SELECT coalesce(m.student_id, '') AS student_id, t.content, t.account_id FROM " + writtenTable(target)
            + " t LEFT JOIN member m ON m.id = coalesce(t.member_id, t.posted_by) WHERE t.id = :id AND (m.id IS NOT NULL OR t.account_id IS NOT NULL)")
        .param("id", id)
        .query(Written.class)
        .optional();
  }

  /** 숨긴 까닭은 단체의 이름으로 올린 것에만 적는다 */
  public void setHidden(FeedTarget target, UUID id, boolean hidden, String reason) {
    if (target == FeedTarget.STORY_ANSWER) {
      jdbcClient.sql("UPDATE story_sticker_answer SET hidden = :hidden WHERE id = :id").param("hidden", hidden).param("id", id).update();
      return;
    }
    jdbcClient.sql("UPDATE " + target.getTable() + " SET hidden = :hidden, hidden_reason = :reason WHERE id = :id")
        .param("hidden", hidden)
        .param("reason", reason, Types.VARCHAR)
        .param("id", id)
        .update();
  }

  /** 단체의 이름으로 올린 것은 지운 운영자를 적는다. 관리자가 지우면 memberId가 null이다 */
  public void delete(FeedTarget target, UUID id, UUID memberId) {
    if (target == FeedTarget.STORY_ANSWER) {
      jdbcClient.sql("UPDATE story_sticker_answer SET deleted_at = coalesce(deleted_at, now()) WHERE id = :id").param("id", id).update();
      return;
    }
    jdbcClient.sql("UPDATE " + target.getTable() + " SET deleted_at = coalesce(deleted_at, now()),"
            + " deleted_by = CASE WHEN account_id IS NOT NULL THEN CAST(:memberId AS uuid) END WHERE id = :id")
        .param("id", id)
        .param("memberId", memberId, Types.OTHER)
        .update();
  }

  // 질문의 답은 단체의 이름으로 쓰지 않는다
  private String writtenTable(FeedTarget target) {
    return target == FeedTarget.STORY_ANSWER
        ? "(SELECT id, content, member_id, CAST(NULL AS uuid) AS posted_by, CAST(NULL AS uuid) AS account_id FROM story_sticker_answer)" : target.getTable();
  }
}
