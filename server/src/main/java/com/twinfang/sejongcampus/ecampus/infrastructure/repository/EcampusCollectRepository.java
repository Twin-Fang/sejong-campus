package com.twinfang.sejongcampus.ecampus.infrastructure.repository;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.ecampus.core.DueTask;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Board;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Course;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Post;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Task;
import com.twinfang.sejongcampus.ecampus.core.NewPost;
import com.twinfang.sejongcampus.ecampus.core.PostKind;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Collection;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

/** 집현캠퍼스에서 모은 것을 저장하고, 알릴 것을 찾는다 */
@Repository
@RequiredArgsConstructor
public class EcampusCollectRepository {

  /** 게시판이 아니라 과목 화면에 바로 올린 자료 */
  private static final long NO_BOARD = 0;
  /** 이 과목에서 끈 알림이 아닌 것. 글과 할 일의 종류 앞에 COURSE_를 붙이면 알림의 종류다 */
  private static final String NOT_MUTED = "'COURSE_' || %s.kind <> ALL (e.muted_kinds)";
  // 뒤늦게 찾은 오래된 글은 알리지 않는다
  private static final int RECENT_DAYS = 7;

  private final JdbcClient jdbcClient;

  /** 다시 볼 때가 된 회원. 비밀번호가 거절된 회원은 새 비밀번호를 저장한 뒤부터 다시 본다 */
  public List<UUID> findDueMembers(Instant checkedBefore) {
    return jdbcClient.sql("""
            SELECT c.member_id FROM ecampus_connection c
            WHERE (c.checked_at IS NULL OR c.checked_at < :checkedBefore)
              AND (c.password_required_at IS NULL OR EXISTS (
                SELECT 1 FROM school_credential s WHERE s.member_id = c.member_id AND s.updated_at > c.password_required_at))
            ORDER BY c.checked_at NULLS FIRST""")
        .param("checkedBefore", Timestamp.from(checkedBefore))
        .query(UUID.class)
        .list();
  }

  /** 과목마다 듣는 회원 */
  public Map<Long, List<UUID>> findMembersByCourse(Collection<UUID> memberIds) {
    Map<Long, List<UUID>> members = new LinkedHashMap<>();
    if (!memberIds.isEmpty()) {
      jdbcClient.sql("SELECT course_id, member_id FROM ecampus_enrollment WHERE member_id IN (:memberIds) ORDER BY course_id, member_id")
          .param("memberIds", memberIds)
          .query(rs -> {
            members.computeIfAbsent(rs.getLong("course_id"), id -> new ArrayList<>()).add(rs.getObject("member_id", UUID.class));
          });
    }
    return members;
  }

  /** 내 과목 화면에 있는 과목만 남긴다 */
  @Transactional
  public void saveCourses(UUID memberId, List<Course> courses, Term term) {
    courses.forEach(course -> {
      jdbcClient.sql("""
              INSERT INTO ecampus_course (id, name, course_number, sections, extracurricular, year, term_code)
              VALUES (:id, :name, :courseNumber, :sections, :extracurricular, :year, :termCode)
              ON CONFLICT (id) DO UPDATE SET name = excluded.name, course_number = excluded.course_number, sections = excluded.sections,
                extracurricular = excluded.extracurricular""")
          .param("id", course.id())
          .param("name", course.name())
          .param("courseNumber", course.courseNumber())
          .param("sections", String.join(",", course.sections()))
          .param("extracurricular", course.extracurricular())
          .param("year", term.year())
          .param("termCode", term.code())
          .update();
      jdbcClient.sql("INSERT INTO ecampus_enrollment (member_id, course_id) VALUES (:memberId, :courseId) ON CONFLICT DO NOTHING")
          .param("memberId", memberId)
          .param("courseId", course.id())
          .update();
    });
    jdbcClient.sql("DELETE FROM ecampus_enrollment WHERE member_id = :memberId AND course_id NOT IN (:courseIds)")
        .param("memberId", memberId)
        .param("courseIds", idsOrNone(courses.stream().map(Course::id).toList()))
        .update();
  }

  public boolean isCollectedAfter(long courseId, Instant time) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM ecampus_course WHERE id = :courseId AND collected_at > :time)")
        .param("courseId", courseId)
        .param("time", Timestamp.from(time))
        .query(Boolean.class)
        .single();
  }

  /** 이 회원의 제출과 시청 상태를 다시 볼 필요가 있는지. 처음 보는 과목이거나 끝나지 않은 할 일이 남은 때다 */
  public boolean needsState(UUID memberId, long courseId, Instant now) {
    return jdbcClient.sql("""
            SELECT EXISTS (SELECT 1 FROM ecampus_enrollment WHERE member_id = :memberId AND course_id = :courseId AND ready_at IS NULL)
              OR EXISTS (SELECT 1 FROM ecampus_task t LEFT JOIN ecampus_task_state s ON s.task_id = t.id AND s.member_id = :memberId
                WHERE t.course_id = :courseId AND t.ends_at > :now AND s.done IS NOT TRUE)""")
        .param("memberId", memberId)
        .param("courseId", courseId)
        .param("now", Timestamp.from(now))
        .query(Boolean.class)
        .single();
  }

  /** 과목의 글과 자료를 통째로 맞춘다. 처음 모으는 과목의 글은 이미 있던 글이라 알리지 않는다 */
  @Transactional
  public void savePosts(long courseId, Map<Board, List<Post>> posts, List<Post> materials, LocalDate today) {
    boolean first = jdbcClient.sql("SELECT collected_at IS NULL FROM ecampus_course WHERE id = :courseId FOR UPDATE")
        .param("courseId", courseId).query(Boolean.class).optional().orElse(true);
    posts.forEach((board, found) -> {
      found.forEach(post -> savePost(courseId, board.kind(), board.id(), post, post.postedOn(),
          first || post.postedOn() == null || post.postedOn().isBefore(today.minusDays(RECENT_DAYS))));
      // 화면에 다 담기지 않은 옛 글은 남긴다. 맨 위에 붙은 글은 옛 글일 수 있어 범위를 잡는 데 쓰지 않는다
      long oldest = found.stream().filter(post -> !post.pinned()).mapToLong(Post::sourceId).min().orElse(0);
      jdbcClient.sql("DELETE FROM ecampus_post WHERE course_id = :courseId AND board_id = :boardId AND source_id >= :oldest AND source_id NOT IN (:ids)")
          .param("courseId", courseId)
          .param("boardId", board.id())
          .param("oldest", oldest)
          .param("ids", idsOrNone(found.stream().map(Post::sourceId).toList()))
          .update();
    });
    // 자료에는 올린 날이 없어, 모으는 동안 새로 생긴 것만 찾은 날을 적는다
    materials.forEach(post -> savePost(courseId, PostKind.MATERIAL, NO_BOARD, post, first ? null : today, first));
    jdbcClient.sql("DELETE FROM ecampus_post WHERE course_id = :courseId AND board_id = 0 AND source_id NOT IN (:ids)")
        .param("courseId", courseId)
        .param("ids", idsOrNone(materials.stream().map(Post::sourceId).toList()))
        .update();
    jdbcClient.sql("DELETE FROM ecampus_post WHERE course_id = :courseId AND board_id <> 0 AND board_id NOT IN (:boardIds)")
        .param("courseId", courseId)
        .param("boardIds", idsOrNone(posts.keySet().stream().map(Board::id).toList()))
        .update();
    jdbcClient.sql("UPDATE ecampus_course SET collected_at = now() WHERE id = :courseId").param("courseId", courseId).update();
  }

  private void savePost(long courseId, PostKind kind, long boardId, Post post, LocalDate postedOn, boolean notified) {
    jdbcClient.sql("""
            INSERT INTO ecampus_post (course_id, kind, board_id, source_id, module, title, posted_on, notified)
            VALUES (:courseId, :kind, :boardId, :sourceId, :module, :title, CAST(:postedOn AS DATE), :notified)
            ON CONFLICT (course_id, board_id, source_id) DO UPDATE SET kind = excluded.kind, title = excluded.title,
              posted_on = CASE WHEN excluded.board_id = 0 THEN ecampus_post.posted_on ELSE excluded.posted_on END""")
        .param("courseId", courseId)
        .param("kind", kind.name())
        .param("boardId", boardId)
        .param("sourceId", post.sourceId())
        .param("module", post.module())
        .param("title", post.title())
        .param("postedOn", postedOn)
        .param("notified", notified)
        .update();
  }

  /** 과목의 과제와 영상, 그리고 이 회원이 냈는지와 다 봤는지 */
  @Transactional
  public void saveTasks(UUID memberId, long courseId, List<Task> tasks) {
    tasks.forEach(task -> {
      UUID taskId = jdbcClient.sql("""
              INSERT INTO ecampus_task (course_id, module_id, kind, title, starts_at, ends_at)
              VALUES (:courseId, :moduleId, :kind, :title, CAST(:startsAt AS TIMESTAMPTZ), CAST(:endsAt AS TIMESTAMPTZ))
              ON CONFLICT (module_id) DO UPDATE SET title = excluded.title, starts_at = excluded.starts_at, ends_at = excluded.ends_at
              RETURNING id""")
          .param("courseId", courseId)
          .param("moduleId", task.moduleId())
          .param("kind", task.kind().name())
          .param("title", task.title())
          .param("startsAt", toTimestamp(task.startsAt()))
          .param("endsAt", toTimestamp(task.endsAt()))
          .query(UUID.class)
          .single();
      if (task.done() == null) {
        jdbcClient.sql("DELETE FROM ecampus_task_state WHERE member_id = :memberId AND task_id = :taskId")
            .param("memberId", memberId).param("taskId", taskId).update();
      } else {
        jdbcClient.sql("""
                INSERT INTO ecampus_task_state (member_id, task_id, done) VALUES (:memberId, :taskId, :done)
                ON CONFLICT (member_id, task_id) DO UPDATE SET done = excluded.done""")
            .param("memberId", memberId).param("taskId", taskId).param("done", task.done()).update();
      }
    });
    jdbcClient.sql("DELETE FROM ecampus_task WHERE course_id = :courseId AND module_id NOT IN (:moduleIds)")
        .param("courseId", courseId)
        .param("moduleIds", idsOrNone(tasks.stream().map(Task::moduleId).toList()))
        .update();
    jdbcClient.sql("UPDATE ecampus_enrollment SET ready_at = now() WHERE member_id = :memberId AND course_id = :courseId AND ready_at IS NULL")
        .param("memberId", memberId)
        .param("courseId", courseId)
        .update();
  }

  public void markChecked(UUID memberId) {
    jdbcClient.sql("UPDATE ecampus_connection SET checked_at = now(), password_required_at = NULL WHERE member_id = :memberId")
        .param("memberId", memberId)
        .update();
  }

  /** 처음 거절됐을 때만 true */
  public boolean requirePassword(UUID memberId) {
    return jdbcClient.sql("UPDATE ecampus_connection SET password_required_at = now() WHERE member_id = :memberId AND password_required_at IS NULL")
        .param("memberId", memberId)
        .update() > 0;
  }

  public void deleteUnusedCourses() {
    jdbcClient.sql("DELETE FROM ecampus_course c WHERE NOT EXISTS (SELECT 1 FROM ecampus_enrollment e WHERE e.course_id = c.id)").update();
  }

  /** 아직 알리지 않은 글과 받을 회원. 회원이 그 과목을 처음 모으기 전에 있던 글과 그 과목에서 끈 알림은 뺀다 */
  public List<NewPost> findNewPosts() {
    return jdbcClient.sql("""
            SELECT e.member_id, p.id, p.course_id, c.name AS course_name, p.kind, p.title
            FROM ecampus_post p JOIN ecampus_course c ON c.id = p.course_id
              JOIN ecampus_enrollment e ON e.course_id = p.course_id AND e.ready_at < p.first_seen_at
            WHERE NOT p.notified AND %s ORDER BY p.posted_on DESC, p.source_id DESC, e.member_id""".formatted(NOT_MUTED.formatted("p")))
        .query(NewPost.class)
        .list();
  }

  public List<UUID> findWaitingPosts() {
    return jdbcClient.sql("SELECT id FROM ecampus_post WHERE NOT notified").query(UUID.class).list();
  }

  public void markNotified(List<UUID> postIds) {
    jdbcClient.sql("UPDATE ecampus_post SET notified = TRUE WHERE id IN (:postIds)").param("postIds", postIds).update();
  }

  /** 그 사이에 마감이고 끝내지 않은 할 일. 비밀번호가 거절돼 지금 상태를 모르는 회원과 그 과목에서 끈 알림은 뺀다 */
  public List<DueTask> findDue(Instant from, Instant until) {
    return jdbcClient.sql("""
            SELECT s.member_id, t.id, t.course_id, c.name AS course_name, t.kind, t.title, t.ends_at
            FROM ecampus_task t JOIN ecampus_course c ON c.id = t.course_id
              JOIN ecampus_enrollment e ON e.course_id = t.course_id
              JOIN ecampus_task_state s ON s.task_id = t.id AND s.member_id = e.member_id AND NOT s.done
              JOIN ecampus_connection m ON m.member_id = e.member_id AND m.password_required_at IS NULL
            WHERE t.ends_at > :from AND t.ends_at <= :until AND %s ORDER BY t.ends_at, t.title""".formatted(NOT_MUTED.formatted("t")))
        .param("from", Timestamp.from(from))
        .param("until", Timestamp.from(until))
        .query(DueTask.class)
        .list();
  }

  private static Timestamp toTimestamp(Instant instant) {
    return instant == null ? null : Timestamp.from(instant);
  }

  // NOT IN에 빈 목록을 넣을 수 없다
  private static List<Long> idsOrNone(List<Long> ids) {
    return ids.isEmpty() ? List.of(-1L) : ids;
  }
}
