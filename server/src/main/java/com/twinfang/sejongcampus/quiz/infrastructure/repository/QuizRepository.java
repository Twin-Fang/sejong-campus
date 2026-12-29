package com.twinfang.sejongcampus.quiz.infrastructure.repository;

import com.twinfang.sejongcampus.quiz.application.dto.response.QuizSummaryResponse;
import com.twinfang.sejongcampus.quiz.core.QuizQuestion;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;
import tools.jackson.databind.json.JsonMapper;

@Repository
@RequiredArgsConstructor
public class QuizRepository {

  private final JdbcClient jdbcClient;
  private final JsonMapper jsonMapper;

  public record QuizRow(UUID id, UUID ownerId, String title, List<QuizQuestion> questions, boolean completed, String hiddenReason, Instant lastOpenedAt,
      Instant updatedAt) {
  }

  public List<QuizSummaryResponse> findSummaries(UUID ownerId) {
    return jdbcClient.sql("""
            SELECT id, title, completed, jsonb_array_length(questions) AS question_count, hidden_reason, last_opened_at, updated_at
            FROM quiz WHERE owner_id = :ownerId ORDER BY updated_at DESC, id""")
        .param("ownerId", ownerId).query(QuizSummaryResponse.class).list();
  }

  public int count(UUID ownerId) {
    return jdbcClient.sql("SELECT count(*) FROM quiz WHERE owner_id = :ownerId").param("ownerId", ownerId).query(Integer.class).single();
  }

  public Optional<QuizRow> find(UUID id) {
    return find(id, "");
  }

  /** 고치기, 방 열기, 숨기기가 겹치지 않게 잠근다 */
  public Optional<QuizRow> findForUpdate(UUID id) {
    return find(id, " FOR UPDATE");
  }

  private Optional<QuizRow> find(UUID id, String lock) {
    return jdbcClient.sql("SELECT * FROM quiz WHERE id = :id" + lock).param("id", id)
        .query((rs, row) -> new QuizRow(rs.getObject("id", UUID.class), rs.getObject("owner_id", UUID.class), rs.getString("title"),
            readQuestions(jsonMapper, rs.getString("questions")), rs.getBoolean("completed"), rs.getString("hidden_reason"),
            instant(rs.getTimestamp("last_opened_at")), instant(rs.getTimestamp("updated_at"))))
        .optional();
  }

  public UUID create(UUID ownerId, String title, List<QuizQuestion> questions) {
    return jdbcClient.sql("INSERT INTO quiz (owner_id, title, questions) VALUES (:ownerId, :title, CAST(:questions AS jsonb)) RETURNING id")
        .param("ownerId", ownerId).param("title", title).param("questions", jsonMapper.writeValueAsString(questions))
        .query(UUID.class).single();
  }

  public void update(UUID id, String title, List<QuizQuestion> questions, boolean completed) {
    jdbcClient.sql("UPDATE quiz SET title = :title, questions = CAST(:questions AS jsonb), completed = :completed, updated_at = now() WHERE id = :id")
        .param("id", id).param("title", title).param("questions", jsonMapper.writeValueAsString(questions)).param("completed", completed)
        .update();
  }

  public void complete(UUID id) {
    jdbcClient.sql("UPDATE quiz SET completed = TRUE, updated_at = now() WHERE id = :id").param("id", id).update();
  }

  public void markOpened(UUID id) {
    jdbcClient.sql("UPDATE quiz SET last_opened_at = now() WHERE id = :id").param("id", id).update();
  }

  public void delete(UUID id) {
    jdbcClient.sql("DELETE FROM quiz WHERE id = :id").param("id", id).update();
  }

  /** 이 학생의 퀴즈와, 이 학생이 연 방에 복사해 둔 문제가 쓰는 사진 */
  public List<UUID> findImageIds(UUID ownerId) {
    return jdbcClient.sql("""
            SELECT DISTINCT CAST(q ->> 'imageId' AS uuid)
            FROM (SELECT questions FROM quiz WHERE owner_id = :ownerId UNION ALL SELECT questions FROM quiz_room WHERE host_id = :ownerId) s,
              jsonb_array_elements(s.questions) q
            WHERE q ->> 'imageId' IS NOT NULL""")
        .param("ownerId", ownerId).query(UUID.class).list();
  }

  static List<QuizQuestion> readQuestions(JsonMapper jsonMapper, String json) {
    return List.of(jsonMapper.readValue(json, QuizQuestion[].class));
  }

  private static Instant instant(Timestamp value) {
    return value == null ? null : value.toInstant();
  }
}
