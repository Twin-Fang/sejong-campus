package com.twinfang.sejongcampus.notification.infrastructure.repository;

import com.twinfang.sejongcampus.notification.application.dto.response.NotificationResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.NotificationStatResponse;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.core.PushStatus;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;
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

  /**
   * 받을 학생 모두의 알림함에 남기고, 기기가 있어 푸시를 보낼 것만 돌려준다. 같은 key로 이미 알린 학생은 건너뛴다.
   * 만든 서버가 바로 보내므로 첫 번째 시도로 적는다
   */
  public List<Outgoing> create(Collection<UUID> memberIds, NotificationMessage message) {
    return jdbcClient.sql("""
            WITH created AS (
              INSERT INTO notification (member_id, domain, sent_key, title, body, path, push_status, push_attempts, pushed_at)
              SELECT m.id, :domain, :key, :title, :body, :path,
                CASE WHEN EXISTS (SELECT 1 FROM push_device d WHERE d.member_id = m.id) THEN 'PENDING' ELSE 'NO_DEVICE' END, 1, now()
              FROM member m WHERE m.id IN (:memberIds)
              ON CONFLICT (member_id, sent_key) DO NOTHING
              RETURNING *),
            linked AS (
              INSERT INTO notification_notice (notification_id, notice_id, position)
              SELECT c.id, n.id, n.position - 1
              FROM created c, unnest(string_to_array(:noticeIds, ',')::uuid[]) WITH ORDINALITY AS n (id, position))
            SELECT id, member_id, domain, title, body, path, push_attempts AS attempts FROM created WHERE push_status = 'PENDING'""")
        .param("memberIds", memberIds)
        .param("domain", message.domain().name())
        .param("key", message.key())
        .param("title", message.title())
        .param("body", message.body())
        .param("path", message.path())
        .param("noticeIds", message.noticeIds().stream().map(UUID::toString).collect(Collectors.joining(",")))
        .query(Outgoing.class)
        .list();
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

  /** 같은 커뮤니티 알림은 알림함과 내 활동 어느 쪽에서 읽어도 둘 다 읽은 것으로 한다 */
  public void syncCommunityRead(UUID memberId) {
    jdbcClient.sql("""
            WITH same AS (
              SELECT n.id, c.id AS community_id, coalesce(n.read_at, c.read_at) AS read_at
              FROM community_notification c JOIN notification n ON n.member_id = c.member_id AND n.sent_key = 'COMMUNITY:' || c.id
              WHERE c.member_id = :memberId AND (n.read_at IS NULL) <> (c.read_at IS NULL)),
            community AS (
              UPDATE community_notification c SET read_at = same.read_at FROM same WHERE c.id = same.community_id AND c.read_at IS NULL)
            UPDATE notification n SET read_at = same.read_at FROM same WHERE n.id = same.id AND n.read_at IS NULL""")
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
