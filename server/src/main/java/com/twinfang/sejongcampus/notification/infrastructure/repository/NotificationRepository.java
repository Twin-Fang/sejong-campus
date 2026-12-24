package com.twinfang.sejongcampus.notification.infrastructure.repository;

import com.twinfang.sejongcampus.notification.application.dto.response.NotificationResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.NotificationStatResponse;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.core.PushStatus;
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

  /** 푸시로 보낼 알림. attempts는 이번을 합친 시도 횟수다 */
  public record Outgoing(UUID id, UUID memberId, String domain, String title, String body, String path, int attempts) {
  }

  // 같은 key로 이미 알렸으면 비어 있다. 만든 서버가 바로 보내므로 첫 번째 시도로 적는다
  public Optional<Outgoing> create(UUID memberId, NotificationMessage message) {
    return jdbcClient.sql("""
            INSERT INTO notification (member_id, domain, sent_key, title, body, path, push_status, push_attempts, pushed_at)
            VALUES (:memberId, :domain, :key, :title, :body, :path, 'PENDING', 1, now())
            ON CONFLICT (member_id, sent_key) DO NOTHING
            RETURNING id, member_id, domain, title, body, path, push_attempts AS attempts""")
        .param("memberId", memberId)
        .param("domain", message.domain().name())
        .param("key", message.key())
        .param("title", message.title())
        .param("body", message.body())
        .param("path", message.path())
        .query(Outgoing.class)
        .optional();
  }

  /** 다시 보낼 알림을 이 서버의 것으로 잡는다. 배포하는 동안 두 서버가 함께 돌아도 한 번만 잡힌다 */
  public List<Outgoing> claimRetries(int limit) {
    return jdbcClient.sql("""
            UPDATE notification SET push_attempts = push_attempts + 1, pushed_at = now()
            WHERE id IN (SELECT id FROM notification
              WHERE push_status = 'PENDING' AND pushed_at < now() - make_interval(mins => push_attempts)
              ORDER BY pushed_at LIMIT :limit FOR UPDATE SKIP LOCKED)
            RETURNING id, member_id, domain, title, body, path, push_attempts AS attempts""")
        .param("limit", limit)
        .query(Outgoing.class)
        .list();
  }

  public void saveResult(UUID id, PushStatus status, int delivered) {
    jdbcClient.sql("UPDATE notification SET push_status = :status, delivered = :delivered WHERE id = :id")
        .param("status", status.name())
        .param("delivered", delivered)
        .param("id", id)
        .update();
  }

  public List<NotificationStatResponse> findStats(int days) {
    return jdbcClient.sql("""
            SELECT (created_at AT TIME ZONE 'Asia/Seoul')::date AS day, domain, count(*) AS total,
              count(*) FILTER (WHERE push_status = 'SENT') AS sent, count(*) FILTER (WHERE push_status = 'NO_DEVICE') AS no_device,
              count(*) FILTER (WHERE push_status = 'FAILED') AS failed, count(*) FILTER (WHERE push_status = 'PENDING') AS waiting
            FROM notification WHERE created_at > now() - make_interval(days => :days) AND push_status <> 'UNKNOWN'
            GROUP BY 1, 2 ORDER BY 1 DESC, 2""")
        .param("days", days)
        .query(NotificationStatResponse.class)
        .list();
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

  /** 알림을 누르지 않고 그 화면을 직접 열어 봤을 때, 그 화면의 알림을 읽은 것으로 한다 */
  public void readByPath(UUID memberId, String path) {
    jdbcClient.sql("UPDATE notification SET read_at = now() WHERE member_id = :memberId AND path = :path AND read_at IS NULL")
        .param("memberId", memberId)
        .param("path", path)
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
        SELECT n.id, n.domain, n.title, n.body, n.path, n.read_at IS NOT NULL AS read, n.created_at,
          (SELECT count(*) FROM notification_notice x WHERE x.notification_id = n.id) AS notice_count
        FROM notification n
        """ + where);
  }
}
