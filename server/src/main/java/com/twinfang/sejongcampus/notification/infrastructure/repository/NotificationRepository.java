package com.twinfang.sejongcampus.notification.infrastructure.repository;

import com.twinfang.sejongcampus.notification.application.dto.response.NotificationResponse;
import com.twinfang.sejongcampus.notification.core.NotificationType;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class NotificationRepository {

  private final JdbcClient jdbcClient;

  // 같은 key로 이미 알렸으면 비어 있다
  public Optional<UUID> create(UUID memberId, NotificationType type, String key, String title, String body) {
    return jdbcClient.sql("""
            INSERT INTO notification (member_id, type, sent_key, title, body) VALUES (:memberId, :type, :key, :title, :body)
            ON CONFLICT (member_id, sent_key) DO NOTHING RETURNING id""")
        .param("memberId", memberId)
        .param("type", type.name())
        .param("key", key)
        .param("title", title)
        .param("body", body)
        .query(UUID.class)
        .optional();
  }

  public void addNotice(UUID notificationId, UUID noticeId, int position) {
    jdbcClient.sql("INSERT INTO notification_notice (notification_id, notice_id, position) VALUES (:id, :noticeId, :position)")
        .param("id", notificationId)
        .param("noticeId", noticeId)
        .param("position", position)
        .update();
  }

  public Page<NotificationResponse> find(UUID memberId, Pageable pageable) {
    List<NotificationResponse> notifications = select("""
            WHERE n.member_id = :memberId ORDER BY n.created_at DESC, n.id LIMIT :limit OFFSET :offset""")
        .param("memberId", memberId)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(NotificationResponse.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*) FROM notification WHERE member_id = :memberId")
        .param("memberId", memberId)
        .query(Long.class)
        .single();
    return new PageImpl<>(notifications, pageable, total);
  }

  public Optional<NotificationResponse> findOne(UUID memberId, UUID id) {
    return select("WHERE n.member_id = :memberId AND n.id = :id")
        .param("memberId", memberId)
        .param("id", id)
        .query(NotificationResponse.class)
        .optional();
  }

  public List<UUID> findNoticeIds(UUID id) {
    return jdbcClient.sql("SELECT notice_id FROM notification_notice WHERE notification_id = :id ORDER BY position")
        .param("id", id)
        .query(UUID.class)
        .list();
  }

  public int countUnread(UUID memberId) {
    return jdbcClient.sql("SELECT count(*) FROM notification WHERE member_id = :memberId AND read_at IS NULL")
        .param("memberId", memberId)
        .query(Integer.class)
        .single();
  }

  public void read(UUID memberId, UUID id) {
    jdbcClient.sql("UPDATE notification SET read_at = now() WHERE id = :id AND member_id = :memberId AND read_at IS NULL")
        .param("id", id)
        .param("memberId", memberId)
        .update();
  }

  public void readAll(UUID memberId) {
    jdbcClient.sql("UPDATE notification SET read_at = now() WHERE member_id = :memberId AND read_at IS NULL")
        .param("memberId", memberId)
        .update();
  }

  public void deleteOld(int days) {
    jdbcClient.sql("DELETE FROM notification WHERE created_at < now() - make_interval(days => :days)")
        .param("days", days)
        .update();
  }

  public boolean isFinished(String runKey) {
    return jdbcClient.sql("SELECT count(*) FROM notification_run WHERE run_key = :key")
        .param("key", runKey)
        .query(Integer.class)
        .single() > 0;
  }

  public void finish(String runKey) {
    jdbcClient.sql("INSERT INTO notification_run (run_key) VALUES (:key) ON CONFLICT DO NOTHING").param("key", runKey).update();
  }

  private JdbcClient.StatementSpec select(String where) {
    return jdbcClient.sql("""
        SELECT n.id, n.type, n.title, n.body, n.read_at IS NOT NULL AS read, n.created_at,
          (SELECT count(*) FROM notification_notice x WHERE x.notification_id = n.id) AS notice_count
        FROM notification n
        """ + where);
  }
}
