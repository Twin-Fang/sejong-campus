package com.twinfang.sejongcampus.feed.infrastructure.repository;

import com.twinfang.sejongcampus.feed.core.FeedTarget;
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

  /** 가장 최근에 좋아하거나 답한 학생의 이름과 그 학생의 수 */
  public record Actors(String latestName, int count) {
  }

  /**
   * author는 실제로 쓴 학생이고, 받는 학생이 자기 댓글의 알림을 받지 않게 거를 때만 쓴다. fromAccount면 authorName이 단체의 이름이다.
   * postReceiverId와 parentReceiverId는 단체의 이름으로 올린 것이면 올린 뒤로 계속 맡고 있는 학생이다. parent는 답글일 때만 있다
   */
  public record WrittenComment(UUID postId, UUID authorId, String authorName, boolean fromAccount, UUID postReceiverId, String postAccountName,
      UUID parentReceiverId, String parentAccountName) {
  }

  /** 글이나 스토리를 올린 학생이 볼 수 있는 학생의 좋아요만 센다. 하나도 없으면 비어 있다 */
  public Optional<Actors> findLikes(FeedTarget target, UUID id, UUID authorId) {
    String likes = target == FeedTarget.STORY
        ? "(SELECT member_id, liked_at AS created_at FROM story_view WHERE story_id = :id AND liked_at IS NOT NULL)"
        : "(SELECT member_id, created_at FROM feed_post_like WHERE post_id = :id)";
    return findPeople(likes, id, authorId);
  }

  /** 스티커에 가장 최근에 답한 학생의 이름과 답한 학생의 수 */
  public Optional<Actors> findAnswers(UUID stickerId, UUID authorId) {
    return findPeople("(SELECT r.member_id, max(r.created_at) AS created_at FROM story_sticker_answer r WHERE r.sticker_id = :id AND " + StoryStickerRepository.ANSWER_SHOWN
        + " GROUP BY r.member_id)", stickerId, authorId);
  }

  private Optional<Actors> findPeople(String people, UUID id, UUID authorId) {
    return jdbcClient.sql("SELECT m.name AS latest_name, count(*) OVER () AS count FROM " + people + " l JOIN member m ON m.id = l.member_id"
            + " WHERE m.id <> :viewerId AND " + FeedVisibility.MEMBER + " ORDER BY l.created_at DESC, m.id LIMIT 1")
        .param("id", id)
        .param("viewerId", authorId)
        .query(Actors.class)
        .optional();
  }

  public Optional<WrittenComment> findComment(UUID commentId) {
    return jdbcClient.sql("""
            SELECT p.id AS post_id, coalesce(c.member_id, c.posted_by) AS author_id, coalesce(a.name, m.name) AS author_name, a.id IS NOT NULL AS from_account,
              %s AS post_receiver_id, pa.name AS post_account_name, %s AS parent_receiver_id, ra.name AS parent_account_name
            FROM feed_comment c JOIN feed_post p ON p.id = c.post_id LEFT JOIN feed_comment r ON r.id = c.parent_id
              LEFT JOIN member m ON m.id = c.member_id LEFT JOIN official_account a ON a.id = c.account_id
              LEFT JOIN official_account pa ON pa.id = p.account_id LEFT JOIN official_account ra ON ra.id = r.account_id
            WHERE c.id = :commentId AND (m.id IS NOT NULL OR a.id IS NOT NULL)""".formatted(receiver("p"), receiver("r")))
        .param("commentId", commentId)
        .query(WrittenComment.class)
        .optional();
  }

  private String receiver(String alias) {
    return "coalesce(%1$s.member_id, (SELECT o.member_id FROM official_operator o WHERE o.account_id = %1$s.account_id AND o.member_id = %1$s.posted_by))"
        .formatted(alias);
  }
}
