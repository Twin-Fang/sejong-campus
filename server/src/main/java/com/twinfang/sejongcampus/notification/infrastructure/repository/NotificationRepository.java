package com.twinfang.sejongcampus.notification.infrastructure.repository;

import com.twinfang.sejongcampus.notification.application.dto.response.NotificationResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.NotificationStatResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.SentNotificationResponse;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.core.PushStatus;
import java.sql.Timestamp;
import java.time.Instant;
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

  /** 관리자가 보낸 테스트 알림의 key는 이 글자로 시작한다 */
  public static final String TEST_KEY = "ADMIN_TEST:";

  private final JdbcClient jdbcClient;

  // 읽기 전에 또 오면 수를 늘리고 맨 위로 올린다. 읽은 뒤에 오면 1개부터 다시 센다
  private static final String MERGE = """
      DO UPDATE SET title = excluded.title, created_at = excluded.created_at, read_at = NULL, delivered = 0,
        push_status = excluded.push_status, push_attempts = excluded.push_attempts, pushed_at = excluded.pushed_at,
        message_count = CASE WHEN notification.read_at IS NULL THEN notification.message_count + 1 ELSE 1 END,
        body = CASE WHEN notification.read_at IS NULL
          THEN excluded.body || ' · 새 메시지 ' || notification.message_count + 1 || '개' ELSE excluded.body END
      """;

  // 읽지 않은 알림은 글만 바꾸고, 읽은 뒤에 내용이 달라졌을 때만 새 알림처럼 다시 보낸다
  private static final String REPLACE = """
      DO UPDATE SET title = excluded.title, body = excluded.body, read_at = NULL,
        created_at = CASE WHEN notification.read_at IS NULL THEN notification.created_at ELSE excluded.created_at END,
        delivered = CASE WHEN notification.read_at IS NULL THEN notification.delivered ELSE 0 END,
        push_status = CASE WHEN notification.read_at IS NULL THEN notification.push_status ELSE excluded.push_status END,
        push_attempts = CASE WHEN notification.read_at IS NULL THEN notification.push_attempts ELSE excluded.push_attempts END,
        pushed_at = CASE WHEN notification.read_at IS NULL THEN notification.pushed_at ELSE excluded.pushed_at END
      WHERE notification.title <> excluded.title
      """;

  /** 푸시로 보낼 알림. attempts는 이번을 합친 시도 횟수다 */
  public record Outgoing(UUID id, UUID memberId, String domain, String title, String body, String path, int attempts, Instant createdAt) {
  }

  /**
   * 받을 학생 모두의 알림함에 남기고, 기기가 있어 푸시를 보낼 것만 돌려준다. 같은 key로 이미 알린 학생은 건너뛴다.
   * 만든 서버가 바로 보내므로 첫 번째 시도로 적는다
   */
  public List<Outgoing> create(Collection<UUID> memberIds, NotificationMessage message) {
    return save(memberIds, message, "DO NOTHING");
  }

  /** create와 같지만, 같은 key로 이미 알린 학생에게는 그 알림을 새 내용으로 바꾸고 몇 번째 메시지인지 본문에 적는다 */
  public List<Outgoing> merge(Collection<UUID> memberIds, NotificationMessage message) {
    return save(memberIds, message, MERGE);
  }

  /** create와 같지만, 같은 key로 이미 알린 학생에게는 그 알림의 내용을 바꾼다 */
  public List<Outgoing> replace(Collection<UUID> memberIds, NotificationMessage message) {
    return save(memberIds, message, REPLACE);
  }

  // 여러 스레드가 같은 학생들의 알림을 함께 바꿔도 서로 기다리다 멈추지 않게 학생 순서를 맞춘다
  private List<Outgoing> save(Collection<UUID> memberIds, NotificationMessage message, String onConflict) {
    return jdbcClient.sql("""
            WITH created AS (
              INSERT INTO notification (member_id, domain, sent_key, title, body, path, push_status, push_attempts, pushed_at)
              SELECT m.id, :domain, :key, :title, :body, :path,
                CASE WHEN EXISTS (SELECT 1 FROM push_device d WHERE d.member_id = m.id) THEN 'PENDING' ELSE 'NO_DEVICE' END, 1, now()
              FROM member m WHERE m.id IN (:memberIds) ORDER BY m.id
              ON CONFLICT (member_id, sent_key) %s
              RETURNING *),
            linked AS (
              INSERT INTO notification_notice (notification_id, notice_id, position)
              SELECT c.id, n.id, n.position - 1
              FROM created c, unnest(string_to_array(:noticeIds, ',')::uuid[]) WITH ORDINALITY AS n (id, position))
            SELECT id, member_id, domain, title, body, path, push_attempts AS attempts, created_at
            FROM created WHERE push_status = 'PENDING'""".formatted(onConflict))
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
            RETURNING id, member_id, domain, title, body, path, push_attempts AS attempts, created_at""")
        .param("limit", limit)
        .query(Outgoing.class)
        .list();
  }

  /** 보내는 사이에 새 메시지가 같은 알림에 묶였으면 그 메시지의 결과를 덮지 않는다 */
  public void saveResult(Outgoing sent, PushStatus status, int delivered) {
    jdbcClient.sql("UPDATE notification SET push_status = :status, delivered = :delivered WHERE id = :id AND created_at = :createdAt")
        .param("status", status.name())
        .param("delivered", delivered)
        .param("id", sent.id())
        .param("createdAt", Timestamp.from(sent.createdAt()))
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
    return new PageImpl<>(notifications, pageable, count(memberId));
  }

  private long count(UUID memberId) {
    return jdbcClient.sql("SELECT count(*) FROM notification WHERE member_id = :memberId")
        .param("memberId", memberId)
        .query(Long.class)
        .single();
  }

  /** 관리자가 보는 한 회원의 알림과 푸시 결과 */
  public Page<SentNotificationResponse> findSent(UUID memberId, Pageable pageable) {
    List<SentNotificationResponse> sent = jdbcClient.sql("""
            SELECT id, domain, title, body, path, push_status, delivered, read_at IS NOT NULL AS read,
              starts_with(sent_key, :testKey) AS test, created_at
            FROM notification WHERE member_id = :memberId ORDER BY created_at DESC, id LIMIT :limit OFFSET :offset""")
        .param("testKey", TEST_KEY)
        .param("memberId", memberId)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(SentNotificationResponse.class)
        .list();
    return new PageImpl<>(sent, pageable, count(memberId));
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
