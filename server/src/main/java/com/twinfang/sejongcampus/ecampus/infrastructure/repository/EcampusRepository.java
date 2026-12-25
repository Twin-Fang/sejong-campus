package com.twinfang.sejongcampus.ecampus.infrastructure.repository;

import com.twinfang.sejongcampus.ecampus.core.PostKind;
import com.twinfang.sejongcampus.ecampus.core.TaskKind;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 회원의 연결과, 그 회원이 듣는 과목의 것만 찾는다 */
@Repository
@RequiredArgsConstructor
public class EcampusRepository {

  public record Connection(Instant connectedAt, Instant checkedAt, boolean passwordRequired) {
  }

  /** sections는 쉼표로 이은 분반이다 */
  public record CourseRow(long id, String name, String courseNumber, String sections, boolean extracurricular, int year, String termCode,
      int newNoticeCount, int newMaterialCount, int todoCount) {
  }

  public record TaskRow(UUID id, long courseId, String courseName, long moduleId, TaskKind kind, String title, Instant startsAt, Instant endsAt,
      Boolean done) {
  }

  public record PostRow(UUID id, long courseId, String courseName, PostKind kind, long boardId, long sourceId, String module, String title,
      LocalDate postedOn, boolean unread) {
  }

  /** 새 글은 이 회원이 과목을 처음 모은 뒤에 찾았고 아직 열지 않은 글이다 */
  private static final String UNREAD = """
      (p.first_seen_at > e.ready_at AND NOT EXISTS (SELECT 1 FROM ecampus_post_read r WHERE r.member_id = e.member_id AND r.post_id = p.id))""";
  /** 지금 할 수 있고 끝내지 않은 일. 아직 열리지 않은 영상은 뺀다 */
  private static final String OPEN = """
      (s.done IS NOT TRUE AND t.ends_at > now() AND (t.starts_at IS NULL OR t.starts_at <= now()))""";
  private static final String TASKS = """
      SELECT t.id, t.course_id, c.name AS course_name, t.module_id, t.kind, t.title, t.starts_at, t.ends_at, s.done
      FROM ecampus_enrollment e JOIN ecampus_course c ON c.id = e.course_id JOIN ecampus_task t ON t.course_id = e.course_id
        LEFT JOIN ecampus_task_state s ON s.task_id = t.id AND s.member_id = e.member_id
      """;
  private static final String POSTS = """
      SELECT p.id, p.course_id, c.name AS course_name, p.kind, p.board_id, p.source_id, p.module, p.title, p.posted_on,
        COALESCE(%s, FALSE) AS unread
      FROM ecampus_enrollment e JOIN ecampus_course c ON c.id = e.course_id JOIN ecampus_post p ON p.course_id = e.course_id
      """.formatted(UNREAD);

  private final JdbcClient jdbcClient;

  public void connect(UUID memberId) {
    jdbcClient.sql("INSERT INTO ecampus_connection (member_id) VALUES (:memberId) ON CONFLICT (member_id) DO UPDATE SET password_required_at = NULL")
        .param("memberId", memberId)
        .update();
  }

  public void disconnect(UUID memberId) {
    jdbcClient.sql("DELETE FROM ecampus_connection WHERE member_id = :memberId").param("memberId", memberId).update();
  }

  public Optional<Connection> findConnection(UUID memberId) {
    return jdbcClient.sql("""
            SELECT c.connected_at, c.checked_at, c.password_required_at IS NOT NULL AND NOT EXISTS (
              SELECT 1 FROM school_credential s WHERE s.member_id = c.member_id AND s.updated_at > c.password_required_at) AS password_required
            FROM ecampus_connection c WHERE c.member_id = :memberId""")
        .param("memberId", memberId)
        .query(Connection.class)
        .optional();
  }

  /** 마지막으로 직접 다시 확인한 지 시간이 지났을 때만 true */
  public boolean startRefresh(UUID memberId, Instant refreshedBefore) {
    return jdbcClient.sql("""
            UPDATE ecampus_connection SET refreshed_at = now()
            WHERE member_id = :memberId AND (refreshed_at IS NULL OR refreshed_at < :refreshedBefore)""")
        .param("memberId", memberId)
        .param("refreshedBefore", Timestamp.from(refreshedBefore))
        .update() > 0;
  }

  public List<CourseRow> findCourses(UUID memberId) {
    return jdbcClient.sql("""
            SELECT c.id, c.name, c.course_number, c.sections, c.extracurricular, c.year, c.term_code,
              (SELECT count(*) FROM ecampus_post p WHERE p.course_id = c.id AND p.kind = 'NOTICE' AND %1$s) AS new_notice_count,
              (SELECT count(*) FROM ecampus_post p WHERE p.course_id = c.id AND p.kind = 'MATERIAL' AND %1$s) AS new_material_count,
              (SELECT count(*) FROM ecampus_task t LEFT JOIN ecampus_task_state s ON s.task_id = t.id AND s.member_id = e.member_id
                WHERE t.course_id = c.id AND %2$s) AS todo_count
            FROM ecampus_enrollment e JOIN ecampus_course c ON c.id = e.course_id
            WHERE e.member_id = :memberId ORDER BY c.extracurricular, c.name, c.id""".formatted(UNREAD, OPEN))
        .param("memberId", memberId)
        .query(CourseRow.class)
        .list();
  }

  public List<TaskRow> findOpenTasks(UUID memberId) {
    return jdbcClient.sql(TASKS + "WHERE e.member_id = :memberId AND " + OPEN + " ORDER BY t.ends_at, t.title, t.id")
        .param("memberId", memberId)
        .query(TaskRow.class)
        .list();
  }

  /** 끝낸 것도 함께 찾는다 */
  public List<TaskRow> findTasksDue(UUID memberId, Instant from, Instant until) {
    return jdbcClient.sql(TASKS + "WHERE e.member_id = :memberId AND t.ends_at >= :from AND t.ends_at < :until ORDER BY t.ends_at, t.title, t.id")
        .param("memberId", memberId)
        .param("from", Timestamp.from(from))
        .param("until", Timestamp.from(until))
        .query(TaskRow.class)
        .list();
  }

  /** 끝내지 않은 것을 마감이 가까운 순서로, 그 뒤에 끝냈거나 지난 것을 최근 순서로 */
  public List<TaskRow> findTasks(UUID memberId, long courseId) {
    return jdbcClient.sql(TASKS + """
            WHERE e.member_id = :memberId AND e.course_id = :courseId
            ORDER BY (s.done IS NOT TRUE AND (t.ends_at IS NULL OR t.ends_at > now())) DESC,
              CASE WHEN s.done IS NOT TRUE AND t.ends_at > now() THEN t.ends_at END, t.ends_at DESC NULLS LAST, t.title, t.id""")
        .param("memberId", memberId)
        .param("courseId", courseId)
        .query(TaskRow.class)
        .list();
  }

  public List<PostRow> findPosts(UUID memberId, long courseId, PostKind kind, int limit, long offset) {
    return jdbcClient.sql(POSTS + """
            WHERE e.member_id = :memberId AND e.course_id = :courseId AND p.kind = :kind
            ORDER BY p.posted_on DESC NULLS LAST, p.source_id DESC LIMIT :limit OFFSET :offset""")
        .param("memberId", memberId)
        .param("courseId", courseId)
        .param("kind", kind.name())
        .param("limit", limit)
        .param("offset", offset)
        .query(PostRow.class)
        .list();
  }

  public long countPosts(UUID memberId, long courseId, PostKind kind) {
    return jdbcClient.sql("""
            SELECT count(*) FROM ecampus_enrollment e JOIN ecampus_post p ON p.course_id = e.course_id
            WHERE e.member_id = :memberId AND e.course_id = :courseId AND p.kind = :kind""")
        .param("memberId", memberId)
        .param("courseId", courseId)
        .param("kind", kind.name())
        .query(Long.class)
        .single();
  }

  public Optional<PostRow> findPost(UUID memberId, UUID postId) {
    return jdbcClient.sql(POSTS + "WHERE e.member_id = :memberId AND p.id = :postId")
        .param("memberId", memberId)
        .param("postId", postId)
        .query(PostRow.class)
        .optional();
  }

  public void readPost(UUID memberId, UUID postId) {
    jdbcClient.sql("INSERT INTO ecampus_post_read (member_id, post_id) VALUES (:memberId, :postId) ON CONFLICT DO NOTHING")
        .param("memberId", memberId)
        .param("postId", postId)
        .update();
  }

  public void readPosts(UUID memberId, long courseId, PostKind kind) {
    jdbcClient.sql("""
            INSERT INTO ecampus_post_read (member_id, post_id)
            SELECT e.member_id, p.id FROM ecampus_enrollment e JOIN ecampus_post p ON p.course_id = e.course_id
            WHERE e.member_id = :memberId AND e.course_id = :courseId AND p.kind = :kind AND %s ON CONFLICT DO NOTHING""".formatted(UNREAD))
        .param("memberId", memberId)
        .param("courseId", courseId)
        .param("kind", kind.name())
        .update();
  }
}
