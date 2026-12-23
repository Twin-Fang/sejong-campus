package com.twinfang.sejongcampus.search.infrastructure.repository;

import com.twinfang.sejongcampus.search.core.AnswerReportReason;
import com.twinfang.sejongcampus.search.core.AnswerReportStatus;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class AnswerReportRepository {

  private static final String MATCHED = " FROM answer_report WHERE (status = 'OPEN') = :open ";

  private final JdbcClient jdbcClient;

  public record AnswerReport(UUID questionHistoryId, AnswerReportReason reason, AnswerReportStatus status,
      Instant createdAt, Instant handledAt, String handledBy) {
  }

  // 여러 번 신고해도 처음 것만 남긴다
  public void create(UUID questionHistoryId, AnswerReportReason reason) {
    jdbcClient.sql("""
            INSERT INTO answer_report (question_history_id, reason) VALUES (:id, :reason)
            ON CONFLICT DO NOTHING""")
        .param("id", questionHistoryId)
        .param("reason", reason.name())
        .update();
  }

  public Set<UUID> findReportedIds(Collection<UUID> questionHistoryIds) {
    if (questionHistoryIds.isEmpty()) {
      return Set.of();
    }
    return jdbcClient.sql("SELECT question_history_id FROM answer_report WHERE question_history_id IN (:ids)")
        .param("ids", questionHistoryIds)
        .query(UUID.class)
        .set();
  }

  public Page<AnswerReport> find(boolean open, Pageable pageable) {
    List<AnswerReport> found = jdbcClient.sql("SELECT question_history_id, reason, status, created_at, handled_at, handled_by"
            + MATCHED + "ORDER BY coalesce(handled_at, created_at) DESC, question_history_id LIMIT :size OFFSET :offset")
        .param("open", open)
        .param("size", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(AnswerReport.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*)" + MATCHED).param("open", open).query(Long.class).single();
    return new PageImpl<>(found, pageable, total);
  }

  // 다시 처리 전으로 돌리면 처리한 기록을 지운다
  public boolean changeStatus(UUID questionHistoryId, AnswerReportStatus status, String admin) {
    return jdbcClient.sql("""
            UPDATE answer_report SET status = :status,
              handled_at = CASE WHEN :status = 'OPEN' THEN NULL ELSE now() END,
              handled_by = CASE WHEN :status = 'OPEN' THEN NULL ELSE :admin END
            WHERE question_history_id = :id""")
        .param("status", status.name())
        .param("admin", admin)
        .param("id", questionHistoryId)
        .update() > 0;
  }
}
