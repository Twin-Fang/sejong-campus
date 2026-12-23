package com.twinfang.sejongcampus.search.infrastructure.repository;

import com.twinfang.sejongcampus.search.core.AnswerFeedbackReason;
import com.twinfang.sejongcampus.search.core.AnswerRating;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class AnswerFeedbackRepository {

  private static final String COLUMNS = "SELECT question_history_id, rating, reason, rated_at FROM answer_feedback ";

  private final JdbcClient jdbcClient;

  public record AnswerFeedback(UUID questionHistoryId, AnswerRating rating, AnswerFeedbackReason reason, Instant ratedAt) {
  }

  public record FeedbackCount(AnswerRating rating, AnswerFeedbackReason reason, long count) {
  }

  public void save(UUID questionHistoryId, AnswerRating rating, AnswerFeedbackReason reason) {
    jdbcClient.sql("""
            INSERT INTO answer_feedback (question_history_id, rating, reason) VALUES (:id, :rating, :reason)
            ON CONFLICT (question_history_id) DO UPDATE
              SET rating = excluded.rating, reason = excluded.reason, rated_at = now()""")
        .param("id", questionHistoryId)
        .param("rating", rating.name())
        .param("reason", reason == null ? null : reason.name())
        .update();
  }

  public void delete(UUID questionHistoryId) {
    jdbcClient.sql("DELETE FROM answer_feedback WHERE question_history_id = :id")
        .param("id", questionHistoryId)
        .update();
  }

  public List<AnswerFeedback> findByIds(Collection<UUID> questionHistoryIds) {
    if (questionHistoryIds.isEmpty()) {
      return List.of();
    }
    return jdbcClient.sql(COLUMNS + "WHERE question_history_id IN (:ids)")
        .param("ids", questionHistoryIds)
        .query(AnswerFeedback.class)
        .list();
  }

  public Page<AnswerFeedback> find(AnswerRating rating, Pageable pageable) {
    List<AnswerFeedback> found = jdbcClient.sql(COLUMNS
            + "WHERE rating = :rating ORDER BY rated_at DESC, question_history_id LIMIT :size OFFSET :offset")
        .param("rating", rating.name())
        .param("size", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(AnswerFeedback.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*) FROM answer_feedback WHERE rating = :rating")
        .param("rating", rating.name()).query(Long.class).single();
    return new PageImpl<>(found, pageable, total);
  }

  public List<FeedbackCount> count() {
    return jdbcClient.sql("SELECT rating, reason, count(*) AS count FROM answer_feedback GROUP BY rating, reason")
        .query(FeedbackCount.class)
        .list();
  }
}
