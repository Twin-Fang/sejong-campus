package com.twinfang.sejongcampus.studentnews.infrastructure.repository;

import com.twinfang.sejongcampus.community.infrastructure.repository.ReporterSql;
import com.twinfang.sejongcampus.studentnews.application.dto.response.AdminStudentNewsResponse.Action;
import com.twinfang.sejongcampus.studentnews.application.dto.response.AdminStudentNewsResponse.Report;
import com.twinfang.sejongcampus.studentnews.application.dto.response.ReportedStudentNewsResponse;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsReportReason;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 소식의 신고와 관리 기록 */
@Repository
@RequiredArgsConstructor
public class StudentNewsReportRepository {

  // 처리 전인 신고가 하나라도 있으면 처리 전이다
  private static final String REPORTED = """
      FROM (
        SELECT news_id, bool_or(handled_at IS NULL) AS open, array_agg(DISTINCT reason) AS reasons, max(created_at) AS reported_at,
          max(handled_at) AS handled_at, (array_agg(handled_by ORDER BY handled_at DESC NULLS LAST))[1] AS handled_by
        FROM student_news_report GROUP BY news_id
      ) t JOIN student_news n ON n.id = t.news_id LEFT JOIN club c ON c.id = n.club_id LEFT JOIN member m ON m.id = n.member_id
        LEFT JOIN official_account a ON a.id = coalesce(n.group_id, n.club_id)
      WHERE t.open = :open
      """;

  private final JdbcClient jdbcClient;

  public void create(UUID newsId, UUID memberId, StudentNewsReportReason reason) {
    jdbcClient.sql("INSERT INTO student_news_report (news_id, member_id, reason) VALUES (:newsId, :memberId, :reason) ON CONFLICT DO NOTHING")
        .param("newsId", newsId).param("memberId", memberId).param("reason", reason.name()).update();
  }

  public void handle(UUID newsId, String adminName) {
    jdbcClient.sql("UPDATE student_news_report SET handled_at = now(), handled_by = :adminName WHERE news_id = :newsId AND handled_at IS NULL")
        .param("newsId", newsId).param("adminName", adminName).update();
  }

  public Page<ReportedStudentNewsResponse> findReported(boolean open, Pageable pageable) {
    List<ReportedStudentNewsResponse> found = jdbcClient.sql("""
            SELECT n.id, n.title, coalesce(c.name, a.name, m.name, '세종캠퍼스') AS host_name, t.reasons, t.reported_at, t.handled_at, t.handled_by,
              n.status = 'APPROVED' AND n.deleted_at IS NULL AND n.ends_at > now() AND coalesce(a.open, TRUE) AS visible
            """ + REPORTED + " ORDER BY CASE WHEN t.open THEN t.reported_at ELSE t.handled_at END DESC, n.id LIMIT :limit OFFSET :offset")
        .param("open", open).param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> new ReportedStudentNewsResponse(rs.getObject("id", UUID.class), rs.getString("title"), rs.getString("host_name"),
            Stream.of((String[]) rs.getArray("reasons").getArray()).map(StudentNewsReportReason::valueOf).toList(),
            rs.getTimestamp("reported_at").toInstant(), toInstant(rs.getTimestamp("handled_at")), rs.getString("handled_by"), rs.getBoolean("visible")))
        .list();
    return new PageImpl<>(found, pageable, countReported(open));
  }

  public long countReported(boolean open) {
    return jdbcClient.sql("SELECT count(*) " + REPORTED).param("open", open).query(Long.class).single();
  }

  public List<Report> findReports(UUID newsId) {
    return jdbcClient.sql("SELECT t.reason, t.created_at, t.handled_at, t.handled_by," + ReporterSql.COLUMNS + "FROM student_news_report t" + ReporterSql.JOIN
            + "WHERE t.news_id = :newsId ORDER BY t.created_at DESC, t.id")
        .param("newsId", newsId)
        .query((rs, row) -> new Report(StudentNewsReportReason.valueOf(rs.getString("reason")), rs.getTimestamp("created_at").toInstant(),
            toInstant(rs.getTimestamp("handled_at")), rs.getString("handled_by"), ReporterSql.read(rs)))
        .list();
  }

  public List<Action> findActions(UUID newsId) {
    return jdbcClient.sql("SELECT type, admin_name, detail, created_at FROM admin_action WHERE target_id = :newsId ORDER BY id DESC")
        .param("newsId", newsId)
        .query(Action.class).list();
  }

  private Instant toInstant(Timestamp timestamp) {
    return timestamp == null ? null : timestamp.toInstant();
  }
}
