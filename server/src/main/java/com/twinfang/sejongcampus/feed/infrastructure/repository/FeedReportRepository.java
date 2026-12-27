package com.twinfang.sejongcampus.feed.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Report;
import com.twinfang.sejongcampus.community.core.ReportReason;
import com.twinfang.sejongcampus.community.infrastructure.repository.ReportedAuthorSql;
import com.twinfang.sejongcampus.community.infrastructure.repository.ReporterSql;
import com.twinfang.sejongcampus.feed.application.dto.response.ReportedFeedResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.ReportedFeedResponse.Account;
import com.twinfang.sejongcampus.feed.core.FeedAudience;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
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
public class FeedReportRepository {

  // 신고를 대상마다 묶는다. 처리 전인 신고가 하나라도 있으면 처리 전이다
  private static final String FROM_REPORTED = """
      FROM (
        SELECT post_id, comment_id, story_id, answer_id, bool_or(handled_at IS NULL) AS open, max(created_at) AS reported_at,
          max(handled_at) AS handled_at, (array_agg(handled_by ORDER BY handled_at DESC NULLS LAST))[1] AS handled_by
        FROM feed_report GROUP BY post_id, comment_id, story_id, answer_id
      ) t
      LEFT JOIN feed_comment c ON c.id = t.comment_id
      LEFT JOIN feed_post p ON p.id = coalesce(t.post_id, c.post_id)
      LEFT JOIN story_sticker_answer r ON r.id = t.answer_id
      LEFT JOIN story_sticker q ON q.id = r.sticker_id
      LEFT JOIN story s ON s.id = coalesce(t.story_id, q.story_id)
      LEFT JOIN official_account a ON a.id = CASE WHEN r.id IS NOT NULL THEN NULL WHEN c.id IS NOT NULL THEN c.account_id ELSE coalesce(p.account_id, s.account_id) END
      LEFT JOIN member m ON m.id = CASE WHEN r.id IS NOT NULL THEN r.member_id WHEN c.id IS NOT NULL THEN coalesce(c.member_id, c.posted_by)
        ELSE coalesce(p.member_id, p.posted_by, s.member_id, s.posted_by) END
      """ + ReportedAuthorSql.JOIN_SUSPENSION + " WHERE t.open = :open AND (m.id IS NOT NULL OR a.id IS NOT NULL) ";
  private static final String TARGET_ID = "coalesce(t.comment_id, t.post_id, t.story_id, t.answer_id)";

  private final JdbcClient jdbcClient;

  public void create(FeedTarget target, UUID id, UUID memberId, ReportReason reason, String detail) {
    jdbcClient.sql("INSERT INTO feed_report (" + target.getReportColumn() + ", member_id, reason, detail) VALUES (:id, :memberId, :reason, :detail) ON CONFLICT DO NOTHING")
        .param("id", id)
        .param("memberId", memberId)
        .param("reason", reason.name())
        .param("detail", detail)
        .update();
  }

  public Page<ReportedFeedResponse> find(boolean open, Pageable pageable) {
    List<ReportedFeedResponse> contents = jdbcClient.sql("SELECT t.comment_id, t.story_id, t.answer_id, " + TARGET_ID + """
             AS id, coalesce(q.text, p.content) AS post_content,
              coalesce(c.content, p.content, r.content, s.content) AS content, coalesce(c.hidden, p.hidden, r.hidden, s.hidden) AS hidden,
              coalesce(c.created_at, p.created_at, r.created_at, s.created_at) AS created_at,
              CASE WHEN c.id IS NOT NULL THEN c.deleted_at WHEN r.id IS NOT NULL THEN r.deleted_at ELSE coalesce(p.deleted_at, s.deleted_at) END AS deleted_at,
              coalesce(p.audience, s.audience) AS audience, 'FULL' AS author_display, a.id AS account_id, a.name AS account_name, t.handled_at, t.handled_by,
            """ + ReportedAuthorSql.COLUMNS + FROM_REPORTED + "ORDER BY CASE WHEN t.open THEN t.reported_at ELSE t.handled_at END DESC, " + TARGET_ID
            + " LIMIT :limit OFFSET :offset")
        .param("open", open)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> toResponse(rs))
        .list();
    long total = jdbcClient.sql("SELECT count(*) " + FROM_REPORTED).param("open", open).query(Long.class).single();
    Map<UUID, List<Report>> reports = findReports(contents.stream().map(ReportedFeedResponse::id).toList());
    return new PageImpl<>(contents.stream().map(content -> content.withReports(reports.get(content.id()))).toList(), pageable, total);
  }

  public void handle(FeedTarget target, UUID id, String adminName) {
    jdbcClient.sql("UPDATE feed_report SET handled_at = now(), handled_by = :adminName WHERE handled_at IS NULL AND " + target.getReportColumn() + " = :id")
        .param("adminName", adminName)
        .param("id", id)
        .update();
  }

  /** 관리자는 신고됐거나 채팅으로 보낸 것만 보고 처리한다. 질문의 답은 그 스토리가 신고됐을 때도 처리한다 */
  public boolean isReviewable(FeedTarget target, UUID id) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM feed_report WHERE " + target.getReportColumn() + " = :id"
            + (target == FeedTarget.STORY_ANSWER
                ? " OR story_id = (SELECT q.story_id FROM story_sticker_answer r JOIN story_sticker q ON q.id = r.sticker_id WHERE r.id = :id)" : "")
            + ") OR EXISTS (SELECT 1 FROM chat_message WHERE shared_id = :id)")
        .param("id", id)
        .query(Boolean.class)
        .single();
  }

  private Map<UUID, List<Report>> findReports(List<UUID> targetIds) {
    if (targetIds.isEmpty()) {
      return Map.of();
    }
    return jdbcClient.sql("SELECT " + TARGET_ID + " AS target_id, t.reason, t.detail, t.created_at, " + ReporterSql.COLUMNS + "FROM feed_report t" + ReporterSql.JOIN
            + "WHERE " + TARGET_ID + " IN (:targetIds) ORDER BY t.created_at DESC, t.id")
        .param("targetIds", targetIds)
        .query((rs, row) -> Map.entry(rs.getObject("target_id", UUID.class),
            new Report(ReportReason.valueOf(rs.getString("reason")), rs.getString("detail"), rs.getTimestamp("created_at").toInstant(), ReporterSql.read(rs))))
        .list()
        .stream()
        .collect(Collectors.groupingBy(Map.Entry::getKey, Collectors.mapping(Map.Entry::getValue, Collectors.toList())));
  }

  private ReportedFeedResponse toResponse(ResultSet rs) throws SQLException {
    FeedTarget target = rs.getObject("comment_id") != null ? FeedTarget.FEED_COMMENT : rs.getObject("answer_id") != null ? FeedTarget.STORY_ANSWER
        : rs.getObject("story_id") != null ? FeedTarget.STORY : FeedTarget.FEED_POST;
    UUID accountId = rs.getObject("account_id", UUID.class);
    return new ReportedFeedResponse(target, rs.getObject("id", UUID.class), target == FeedTarget.FEED_COMMENT || target == FeedTarget.STORY_ANSWER ? rs.getString("post_content") : null,
        rs.getString("content"), FeedAudience.valueOf(rs.getString("audience")), rs.getBoolean("hidden"), rs.getTimestamp("created_at").toInstant(),
        accountId == null ? null : new Account(accountId, rs.getString("account_name")),
        rs.getObject("author_id") == null ? null : ReportedAuthorSql.read(rs), List.of(), toInstant(rs.getTimestamp("handled_at")), rs.getString("handled_by"), List.of(),
        toInstant(rs.getTimestamp("deleted_at")), List.of());
  }

  private Instant toInstant(Timestamp timestamp) {
    return timestamp == null ? null : timestamp.toInstant();
  }
}
