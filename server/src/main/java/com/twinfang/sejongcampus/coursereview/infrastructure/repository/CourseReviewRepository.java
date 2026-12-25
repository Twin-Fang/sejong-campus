package com.twinfang.sejongcampus.coursereview.infrastructure.repository;

import com.twinfang.sejongcampus.common.core.SearchQuery;
import com.twinfang.sejongcampus.common.infrastructure.repository.SearchSql;
import com.twinfang.sejongcampus.community.infrastructure.repository.ReporterSql;
import com.twinfang.sejongcampus.coursereview.application.dto.request.CourseReviewRequest;
import com.twinfang.sejongcampus.coursereview.application.dto.response.CourseReviewResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.CourseSummaryResponse;
import com.twinfang.sejongcampus.coursereview.application.dto.response.ReportedReviewResponse.Report;
import com.twinfang.sejongcampus.coursereview.application.dto.response.ReportedReviewResponse;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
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
public class CourseReviewRepository {

  private static final String SELECT = """
      SELECT r.id, r.course_number, r.course_name, r.instructor, r.rating, r.workload, r.exam, r.content, r.created_at,
        (SELECT count(*) FROM course_review_like l WHERE l.review_id = r.id) AS like_count,
        EXISTS (SELECT 1 FROM course_review_like l WHERE l.review_id = r.id AND l.member_id = :viewerId) AS liked,
        r.member_id = :viewerId AS mine, r.hidden_at IS NOT NULL AS hidden
      FROM course_review r
      """;

  private final JdbcClient jdbcClient;

  // 검색어가 비어 있으면 최근에 강의평이 올라온 강의부터 준다
  public Page<CourseSummaryResponse> findCourses(SearchQuery query, Pageable pageable) {
    String grouped = """
        FROM course_review WHERE hidden_at IS NULL AND deleted_at IS NULL
          AND """ + SearchSql.matches("course_name", "instructor", "course_number") + """
        GROUP BY course_number, instructor
        """;
    List<CourseSummaryResponse> found = jdbcClient.sql("""
            SELECT course_number, max(course_name) AS course_name, instructor, round(avg(rating), 1) AS average_rating,
              count(*) AS review_count
            """ + grouped + "ORDER BY max(created_at) DESC, course_number, instructor LIMIT :limit OFFSET :offset")
        .param("patterns", query.patternArray())
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(CourseSummaryResponse.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*) FROM (SELECT 1 " + grouped + ") courses")
        .param("patterns", query.patternArray())
        .query(Long.class)
        .single();
    return new PageImpl<>(found, pageable, total);
  }

  public List<CourseSummaryResponse> findSummaries(List<String> courseNumbers) {
    if (courseNumbers.isEmpty()) {
      return List.of();
    }
    return jdbcClient.sql("""
            SELECT course_number, max(course_name) AS course_name, instructor, round(avg(rating), 1) AS average_rating,
              count(*) AS review_count
            FROM course_review WHERE hidden_at IS NULL AND deleted_at IS NULL AND course_number IN (:courseNumbers) GROUP BY course_number, instructor""")
        .param("courseNumbers", courseNumbers)
        .query(CourseSummaryResponse.class)
        .list();
  }

  public Page<CourseReviewResponse> findByCourse(String courseNumber, String instructor, UUID viewerId, Pageable pageable) {
    String where = "WHERE r.course_number = :courseNumber AND r.instructor = :instructor AND r.hidden_at IS NULL AND r.deleted_at IS NULL ";
    List<CourseReviewResponse> found = jdbcClient.sql(
            SELECT + where + "ORDER BY like_count DESC, r.created_at DESC, r.id LIMIT :limit OFFSET :offset")
        .param("viewerId", viewerId)
        .param("courseNumber", courseNumber)
        .param("instructor", instructor)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(CourseReviewResponse.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*) FROM course_review r " + where)
        .param("courseNumber", courseNumber)
        .param("instructor", instructor)
        .query(Long.class)
        .single();
    return new PageImpl<>(found, pageable, total);
  }

  public List<CourseReviewResponse> findMine(UUID memberId) {
    return jdbcClient.sql(SELECT + "WHERE r.member_id = :viewerId AND r.deleted_at IS NULL ORDER BY r.created_at DESC")
        .param("viewerId", memberId)
        .query(CourseReviewResponse.class)
        .list();
  }

  public Optional<CourseReviewResponse> findById(UUID id, UUID viewerId) {
    return jdbcClient.sql(SELECT + "WHERE r.id = :id AND r.deleted_at IS NULL")
        .param("id", id)
        .param("viewerId", viewerId)
        .query(CourseReviewResponse.class)
        .optional();
  }

  /** 강의평을 쓴 학생과 과목 이름 */
  public record Written(String studentId, String courseName) {
  }

  public Optional<Written> findWritten(UUID id) {
    return jdbcClient.sql("SELECT m.student_id, r.course_name FROM course_review r JOIN member m ON m.id = r.member_id WHERE r.id = :id")
        .param("id", id)
        .query(Written.class)
        .optional();
  }

  public UUID findAuthorId(UUID id) {
    return jdbcClient.sql("SELECT member_id FROM course_review WHERE id = :id").param("id", id).query(UUID.class).single();
  }

  public Set<String> findReviewedCourseNumbers(UUID memberId) {
    return jdbcClient.sql("SELECT course_number FROM course_review WHERE member_id = :memberId AND deleted_at IS NULL")
        .param("memberId", memberId)
        .query(String.class)
        .set();
  }

  // 이 과목에 이미 썼으면 비어 있다
  public Optional<UUID> create(UUID memberId, String courseName, CourseReviewRequest request) {
    return jdbcClient.sql("""
            INSERT INTO course_review (member_id, course_number, course_name, instructor, rating, workload, exam, content)
            VALUES (:memberId, :courseNumber, :courseName, :instructor, :rating, :workload, :exam, :content)
            ON CONFLICT (member_id, course_number) DO NOTHING RETURNING id""")
        .param("memberId", memberId)
        .param("courseNumber", request.courseNumber())
        .param("courseName", courseName)
        .param("instructor", request.instructor().strip())
        .param("rating", request.rating())
        .param("workload", request.workload().name())
        .param("exam", request.exam().name())
        .param("content", request.content().strip())
        .query(UUID.class)
        .optional();
  }

  public void update(UUID id, CourseReviewRequest request) {
    jdbcClient.sql("""
            UPDATE course_review SET instructor = :instructor, rating = :rating, workload = :workload, exam = :exam, content = :content
            WHERE id = :id AND deleted_at IS NULL""")
        .param("id", id)
        .param("instructor", request.instructor().strip())
        .param("rating", request.rating())
        .param("workload", request.workload().name())
        .param("exam", request.exam().name())
        .param("content", request.content().strip())
        .update();
  }

  // 동시에 두 번 지워도 한 번만 true다. 한 과목에 하나라는 제약이 있어, 다시 쓸 수 있게 지운 것의 학수번호를 비켜 둔다
  public boolean delete(UUID id) {
    return jdbcClient.sql("""
            UPDATE course_review SET deleted_at = now(), course_number = 'DEL-' || left(replace(CAST(id AS text), '-', ''), 16)
            WHERE id = :id AND deleted_at IS NULL""").param("id", id).update() == 1;
  }

  // 새로 눌렀으면 true다
  public boolean like(UUID id, UUID memberId) {
    return jdbcClient.sql("INSERT INTO course_review_like (review_id, member_id) VALUES (:id, :memberId) ON CONFLICT DO NOTHING")
        .param("id", id)
        .param("memberId", memberId)
        .update() == 1;
  }

  public void unlike(UUID id, UUID memberId) {
    jdbcClient.sql("DELETE FROM course_review_like WHERE review_id = :id AND member_id = :memberId")
        .param("id", id)
        .param("memberId", memberId)
        .update();
  }

  public void report(UUID id, UUID memberId, String reason) {
    jdbcClient.sql("""
            INSERT INTO course_review_report (review_id, member_id, reason) VALUES (:id, :memberId, :reason)
            ON CONFLICT DO NOTHING""")
        .param("id", id)
        .param("memberId", memberId)
        .param("reason", reason)
        .update();
  }

  // hidden이면 숨긴 강의평을, 아니면 처리하지 않은 신고가 있는 강의평을 준다
  public Page<ReportedReviewResponse> findReported(boolean hidden, Pageable pageable) {
    String where = hidden ? "WHERE r.hidden_at IS NOT NULL " : """
        WHERE r.hidden_at IS NULL
          AND EXISTS (SELECT 1 FROM course_review_report p WHERE p.review_id = r.id AND p.handled_at IS NULL)
        """;
    List<ReportedReviewResponse> found = jdbcClient.sql("""
            SELECT r.id, r.course_name, r.instructor, r.rating, r.content, r.created_at, r.hidden_at, r.hidden_by, r.deleted_at,
              r.member_id, m.student_id, m.name
            FROM course_review r JOIN member m ON m.id = r.member_id
            """ + where + "ORDER BY r.created_at DESC, r.id LIMIT :limit OFFSET :offset")
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> new ReportedReviewResponse(rs.getObject("id", UUID.class), rs.getString("course_name"),
            rs.getString("instructor"), rs.getInt("rating"), rs.getString("content"),
            rs.getObject("member_id", UUID.class), rs.getString("student_id"), rs.getString("name"),
            List.of(), instant(rs, "created_at"), instant(rs, "hidden_at"),
            rs.getString("hidden_by"), instant(rs, "deleted_at")))
        .list();
    long total = jdbcClient.sql("SELECT count(*) FROM course_review r " + where).query(Long.class).single();
    Map<UUID, List<Report>> reports = findReports(found.stream().map(ReportedReviewResponse::id).toList());
    return new PageImpl<>(found.stream().map(it -> it.withReports(reports.getOrDefault(it.id(), List.of()))).toList(), pageable, total);
  }

  private Map<UUID, List<Report>> findReports(List<UUID> ids) {
    if (ids.isEmpty()) {
      return Map.of();
    }
    return jdbcClient.sql("SELECT t.review_id, t.reason, t.created_at," + ReporterSql.COLUMNS + "FROM course_review_report t" + ReporterSql.JOIN
            + "WHERE t.review_id IN (:ids) ORDER BY t.created_at")
        .param("ids", ids)
        .query((rs, row) -> Map.entry(rs.getObject("review_id", UUID.class),
            new Report(rs.getString("reason"), instant(rs, "created_at"), ReporterSql.read(rs))))
        .list()
        .stream()
        .collect(Collectors.groupingBy(Map.Entry::getKey, Collectors.mapping(Map.Entry::getValue, Collectors.toList())));
  }

  // hiddenBy가 null이면 다시 보이게 한다
  public boolean setHidden(UUID id, String hiddenBy) {
    return jdbcClient.sql("""
            UPDATE course_review SET hidden_by = :hiddenBy,
              hidden_at = CASE WHEN CAST(:hiddenBy AS text) IS NULL THEN NULL ELSE now() END
            WHERE id = :id""")
        .param("id", id)
        .param("hiddenBy", hiddenBy)
        .update() == 1;
  }

  public void handleReports(UUID id) {
    jdbcClient.sql("UPDATE course_review_report SET handled_at = now() WHERE review_id = :id AND handled_at IS NULL")
        .param("id", id)
        .update();
  }

  private Instant instant(ResultSet rs, String column) throws SQLException {
    return rs.getTimestamp(column) == null ? null : rs.getTimestamp(column).toInstant();
  }
}
