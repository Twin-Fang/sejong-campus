package com.twinfang.sejongcampus.community.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.MemberContentResponse;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Author;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Report;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.core.ReportReason;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Map;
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
public class CommunityReportRepository {

  // 신고를 글이나 댓글마다 묶는다. 처리 전인 신고가 하나라도 있으면 처리 전이다. 지운 댓글은 빠진다
  private static final String FROM_REPORTED = """
      FROM (
        SELECT post_id, comment_id, bool_or(handled_at IS NULL) AS open, max(created_at) AS reported_at,
          max(handled_at) AS handled_at, (array_agg(handled_by ORDER BY handled_at DESC NULLS LAST))[1] AS handled_by
        FROM community_report GROUP BY post_id, comment_id
      ) t
      LEFT JOIN community_comment c ON c.id = t.comment_id
      JOIN community_post p ON p.id = coalesce(t.post_id, c.post_id)
      JOIN community_board b ON b.id = p.board_id
      JOIN member m ON m.id = CASE WHEN c.id IS NULL THEN p.member_id ELSE c.member_id END
      LEFT JOIN suspension suspended ON suspended.student_id = m.student_id AND suspended.scope = 'COMMUNITY'
        AND suspended.lifted_at IS NULL AND (suspended.ends_at IS NULL OR suspended.ends_at > now())
      WHERE t.open = :open AND c.deleted_at IS NULL
      """;

  private final JdbcClient jdbcClient;

  public void create(CommunityTarget target, UUID id, UUID memberId, ReportReason reason, String detail) {
    jdbcClient.sql("INSERT INTO community_report (" + column(target) + """
            , member_id, reason, detail)
            VALUES (:id, :memberId, :reason, :detail) ON CONFLICT DO NOTHING""")
        .param("id", id)
        .param("memberId", memberId)
        .param("reason", reason.name())
        .param("detail", detail)
        .update();
  }

  public Page<ReportedContentResponse> find(boolean open, Pageable pageable) {
    List<ReportedContentResponse> contents = jdbcClient.sql("""
            SELECT t.comment_id, p.id AS post_id, b.name AS board_name, p.title, coalesce(c.content, p.content) AS content,
              coalesce(c.hidden, p.hidden) AS hidden, coalesce(c.created_at, p.created_at) AS created_at,
              coalesce(c.author_display, p.author_display) AS author_display, m.student_id, m.name AS member_name, m.major,
              m.id AS author_id, suspended.id IS NOT NULL AS suspended, suspended.ends_at,
              (SELECT count(*) FROM suspension s WHERE s.student_id = m.student_id
                AND (s.lifted_at IS NOT NULL OR s.ends_at <= now())) AS past_suspensions,
              t.handled_at, t.handled_by
            """ + FROM_REPORTED + """
            ORDER BY CASE WHEN t.open THEN t.reported_at ELSE t.handled_at END DESC, coalesce(t.comment_id, t.post_id)
            LIMIT :limit OFFSET :offset""")
        .param("open", open)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> toResponse(rs))
        .list();
    long total = jdbcClient.sql("SELECT count(*) " + FROM_REPORTED).param("open", open).query(Long.class).single();
    Map<UUID, List<Report>> reports = findReports(contents.stream().map(ReportedContentResponse::id).toList());
    return new PageImpl<>(contents.stream().map(content -> content.withReports(reports.get(content.id()))).toList(), pageable, total);
  }

  // 한 회원이 쓴 글과 댓글을 최근 것부터 섞어서 준다. 지운 댓글은 내용이 없어 뺀다
  public Page<MemberContentResponse> findByMember(UUID memberId, Pageable pageable) {
    String contents = """
        FROM (
          SELECT 'POST' AS target, p.id, p.id AS post_id, p.content, p.hidden, p.created_at, p.author_display AS display
          FROM community_post p WHERE p.member_id = :memberId
          UNION ALL
          SELECT 'COMMENT', c.id, c.post_id, c.content, c.hidden, c.created_at, c.author_display
          FROM community_comment c WHERE c.member_id = :memberId AND c.deleted_at IS NULL
        ) t JOIN community_post p ON p.id = t.post_id JOIN community_board b ON b.id = p.board_id
        """;
    List<MemberContentResponse> found = jdbcClient.sql("""
            SELECT t.target, t.id, b.name AS board_name, p.title, t.content, t.hidden, t.created_at, t.display
            """ + contents + "ORDER BY t.created_at DESC, t.id LIMIT :limit OFFSET :offset")
        .param("memberId", memberId)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(MemberContentResponse.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*) " + contents).param("memberId", memberId).query(Long.class).single();
    return new PageImpl<>(found, pageable, total);
  }

  public void handle(CommunityTarget target, UUID id, String adminName) {
    jdbcClient.sql("UPDATE community_report SET handled_at = now(), handled_by = :adminName WHERE handled_at IS NULL AND "
            + column(target) + " = :id")
        .param("adminName", adminName)
        .param("id", id)
        .update();
  }

  private Map<UUID, List<Report>> findReports(List<UUID> targetIds) {
    if (targetIds.isEmpty()) {
      return Map.of();
    }
    return jdbcClient.sql("""
            SELECT coalesce(comment_id, post_id) AS target_id, reason, detail, created_at FROM community_report
            WHERE comment_id IN (:targetIds) OR post_id IN (:targetIds) ORDER BY created_at DESC, id""")
        .param("targetIds", targetIds)
        .query((rs, row) -> Map.entry(rs.getObject("target_id", UUID.class),
            new Report(ReportReason.valueOf(rs.getString("reason")), rs.getString("detail"), rs.getTimestamp("created_at").toInstant())))
        .stream()
        .collect(Collectors.groupingBy(Map.Entry::getKey, Collectors.mapping(Map.Entry::getValue, Collectors.toList())));
  }

  private ReportedContentResponse toResponse(ResultSet rs) throws SQLException {
    UUID commentId = rs.getObject("comment_id", UUID.class);
    Author author = new Author(rs.getObject("author_id", UUID.class), rs.getString("student_id"), rs.getString("member_name"), rs.getString("major"),
        AuthorDisplay.valueOf(rs.getString("author_display")), rs.getBoolean("suspended"),
        toInstant(rs.getTimestamp("ends_at")), rs.getInt("past_suspensions"));
    return new ReportedContentResponse(commentId == null ? CommunityTarget.POST : CommunityTarget.COMMENT,
        commentId == null ? rs.getObject("post_id", UUID.class) : commentId, rs.getString("board_name"), rs.getString("title"),
        rs.getString("content"), rs.getBoolean("hidden"), rs.getTimestamp("created_at").toInstant(), author, List.of(),
        toInstant(rs.getTimestamp("handled_at")), rs.getString("handled_by"), List.of());
  }

  private Instant toInstant(Timestamp timestamp) {
    return timestamp == null ? null : timestamp.toInstant();
  }

  private String column(CommunityTarget target) {
    return target == CommunityTarget.POST ? "post_id" : "comment_id";
  }
}
