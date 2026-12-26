package com.twinfang.sejongcampus.community.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Report;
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

  // 신고를 글이나 댓글마다 묶는다. 처리 전인 신고가 하나라도 있으면 처리 전이다. 지울 때 내용을 비우던 때의 댓글은 볼 것이 없어 빠진다
  private static final String FROM_REPORTED = """
      FROM (
        SELECT post_id, comment_id, bool_or(handled_at IS NULL) AS open, max(created_at) AS reported_at,
          max(handled_at) AS handled_at, (array_agg(handled_by ORDER BY handled_at DESC NULLS LAST))[1] AS handled_by
        FROM community_report GROUP BY post_id, comment_id
      ) t
      LEFT JOIN community_comment c ON c.id = t.comment_id
      JOIN community_post p ON p.id = coalesce(t.post_id, c.post_id)
      LEFT JOIN gathering g ON g.post_id = p.id
      LEFT JOIN market_item i ON i.post_id = p.id AND g.post_id IS NULL
      JOIN community_board b ON b.id = p.board_id
      JOIN member m ON m.id = CASE WHEN c.id IS NULL THEN p.member_id ELSE c.member_id END
      """ + ReportedAuthorSql.JOIN_SUSPENSION + """
      WHERE t.open = :open AND (c.deleted_at IS NULL OR c.content <> '')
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
            SELECT t.comment_id, p.id AS post_id, i.post_id AS market_post_id, g.post_id AS gather_post_id, b.name AS board_name, p.title, coalesce(c.content, p.content) AS content,
              coalesce(c.hidden, p.hidden) AS hidden, coalesce(c.created_at, p.created_at) AS created_at,
              CASE WHEN c.id IS NULL THEN p.deleted_at ELSE c.deleted_at END AS deleted_at,
              coalesce(c.author_display, p.author_display) AS author_display,
              t.handled_at, t.handled_by,
            """ + ReportedAuthorSql.COLUMNS + FROM_REPORTED + """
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
            SELECT coalesce(t.comment_id, t.post_id) AS target_id, t.reason, t.detail, t.created_at,
            """ + ReporterSql.COLUMNS + "FROM community_report t" + ReporterSql.JOIN + """
            WHERE t.comment_id IN (:targetIds) OR t.post_id IN (:targetIds) ORDER BY t.created_at DESC, t.id""")
        .param("targetIds", targetIds)
        .query((rs, row) -> Map.entry(rs.getObject("target_id", UUID.class),
            new Report(ReportReason.valueOf(rs.getString("reason")), rs.getString("detail"), rs.getTimestamp("created_at").toInstant(),
                ReporterSql.read(rs))))
        .list()
        .stream()
        .collect(Collectors.groupingBy(Map.Entry::getKey, Collectors.mapping(Map.Entry::getValue, Collectors.toList())));
  }

  private ReportedContentResponse toResponse(ResultSet rs) throws SQLException {
    UUID commentId = rs.getObject("comment_id", UUID.class);
    return new ReportedContentResponse(commentId == null ? CommunityTarget.POST : CommunityTarget.COMMENT,
        commentId == null ? rs.getObject("post_id", UUID.class) : commentId, rs.getObject("market_post_id", UUID.class),
        rs.getObject("gather_post_id", UUID.class),
        rs.getString("board_name"), rs.getString("title"),
        rs.getString("content"), rs.getBoolean("hidden"), rs.getTimestamp("created_at").toInstant(), ReportedAuthorSql.read(rs), List.of(),
        toInstant(rs.getTimestamp("handled_at")), rs.getString("handled_by"), List.of(),
        toInstant(rs.getTimestamp("deleted_at")));
  }

  private Instant toInstant(Timestamp timestamp) {
    return timestamp == null ? null : timestamp.toInstant();
  }

  private String column(CommunityTarget target) {
    return target == CommunityTarget.POST ? "post_id" : "comment_id";
  }
}
