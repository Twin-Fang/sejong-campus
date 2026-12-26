package com.twinfang.sejongcampus.notification.infrastructure.repository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 테스트 알림을 눌렀을 때 실제로 있는 화면이 열리게, 그 회원이 볼 수 있는 가장 최근 것을 찾는다
@Repository
@RequiredArgsConstructor
public class NotificationSampleRepository {

  private final JdbcClient jdbcClient;

  public record SampleNotice(UUID id, String category, String title) {
  }

  public record SampleTarget(UUID id, String title) {
  }

  /** 분야마다 가장 최근 공지 하나 */
  public List<SampleNotice> findNotices() {
    return jdbcClient.sql("""
            SELECT DISTINCT ON (category) id, category, title FROM notice
            WHERE source_gone_at IS NULL ORDER BY category, published_at DESC, id""")
        .query(SampleNotice.class)
        .list();
  }

  public Optional<SampleTarget> findPost() {
    return jdbcClient.sql("""
            SELECT p.id, p.title FROM community_post p JOIN community_board b ON b.id = p.board_id
            WHERE NOT p.hidden AND p.deleted_at IS NULL AND NOT b.hidden AND NOT b.freshman_only
              AND NOT EXISTS (SELECT 1 FROM market_item i WHERE i.post_id = p.id)
              AND NOT EXISTS (SELECT 1 FROM gathering g WHERE g.post_id = p.id)
            ORDER BY p.created_at DESC LIMIT 1""")
        .query(SampleTarget.class)
        .optional();
  }

  public Optional<SampleTarget> findMarketItem() {
    return jdbcClient.sql("""
            SELECT p.id, p.title FROM market_item i JOIN community_post p ON p.id = i.post_id
            WHERE i.type <> 'MEAL' AND NOT p.hidden AND p.deleted_at IS NULL ORDER BY p.created_at DESC LIMIT 1""")
        .query(SampleTarget.class)
        .optional();
  }

  public Optional<SampleTarget> findChatRoom(UUID memberId) {
    return jdbcClient.sql("""
            SELECT r.id, r.title FROM chat_participant p JOIN chat_room r ON r.id = p.room_id
            WHERE p.member_id = :memberId AND p.left_at IS NULL ORDER BY r.last_message_at DESC LIMIT 1""")
        .param("memberId", memberId)
        .query(SampleTarget.class)
        .optional();
  }

  /** 부원인 동아리가 있으면 그 동아리를 준다 */
  public Optional<SampleTarget> findClub(UUID memberId) {
    return jdbcClient.sql("""
            SELECT c.id, c.name AS title FROM club c LEFT JOIN club_member m ON m.club_id = c.id AND m.member_id = :memberId
            ORDER BY m.id IS NULL, c.name LIMIT 1""")
        .param("memberId", memberId)
        .query(SampleTarget.class)
        .optional();
  }

  public Optional<UUID> findFeedPost(UUID memberId) {
    return jdbcClient.sql("SELECT id FROM feed_post WHERE member_id = :memberId AND NOT hidden AND deleted_at IS NULL ORDER BY created_at DESC LIMIT 1")
        .param("memberId", memberId)
        .query(UUID.class)
        .optional();
  }

  public Optional<UUID> findInquiry(UUID memberId) {
    return jdbcClient.sql("SELECT id FROM inquiry WHERE member_id = :memberId ORDER BY created_at DESC LIMIT 1")
        .param("memberId", memberId)
        .query(UUID.class)
        .optional();
  }
}
