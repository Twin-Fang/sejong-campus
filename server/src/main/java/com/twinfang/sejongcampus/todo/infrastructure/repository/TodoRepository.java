package com.twinfang.sejongcampus.todo.infrastructure.repository;

import com.twinfang.sejongcampus.todo.application.dto.response.TodoCountResponse;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class TodoRepository {

  /** 별칭 t인 할 일이 그 날에 있는지 */
  static final String OCCURS = """
      (t.start_date <= %1$s AND (t.end_date IS NULL OR t.end_date >= %1$s)
        AND (t.repeat_days = 0 OR (t.repeat_days >> (EXTRACT(ISODOW FROM %1$s)::int - 1)) & 1 = 1)
        AND NOT EXISTS (SELECT 1 FROM todo_skip k WHERE k.todo_id = t.id AND k.day = %1$s))
      """;
  static final String OCCURS_ON_DAY = OCCURS.formatted("CAST(:day AS date)");

  private final JdbcClient jdbcClient;

  /** endDate가 비어 있으면 끝나지 않은 반복이다 */
  public record TodoRow(UUID id, UUID seriesId, UUID categoryId, String content, LocalDate startDate, LocalDate endDate, int repeatDays) {
  }

  public record DayRow(UUID id, UUID categoryId, String content, int repeatDays, boolean done, int cheerCount) {
  }

  public List<DayRow> findDay(UUID memberId, LocalDate day) {
    return jdbcClient.sql("""
            SELECT t.id, t.category_id, t.content, t.repeat_days, d.todo_id IS NOT NULL AS done,
              (SELECT count(*) FROM todo_cheer h WHERE h.todo_id = t.id AND h.day = :day) AS cheer_count
            FROM todo t JOIN todo_category c ON c.id = t.category_id LEFT JOIN todo_done d ON d.todo_id = t.id AND d.day = :day
            WHERE c.member_id = :memberId AND %s ORDER BY t.created_at, t.id""".formatted(OCCURS_ON_DAY))
        .param("memberId", memberId)
        .param("day", day)
        .query(DayRow.class)
        .list();
  }

  /** 할 일이 있는 날만 준다 */
  public List<TodoCountResponse> countDays(UUID memberId, LocalDate from, LocalDate to) {
    return jdbcClient.sql("""
            SELECT s.day AS date, count(*) AS total, count(d.todo_id) AS done
            FROM (SELECT g::date AS day FROM generate_series(CAST(:from AS timestamp), CAST(:to AS timestamp), INTERVAL '1 day') g) s
              JOIN todo_category c ON c.member_id = :memberId JOIN todo t ON t.category_id = c.id AND %s
              LEFT JOIN todo_done d ON d.todo_id = t.id AND d.day = s.day
            GROUP BY s.day""".formatted(OCCURS.formatted("s.day")))
        .param("memberId", memberId)
        .param("from", from)
        .param("to", to)
        .query(TodoCountResponse.class)
        .list();
  }

  /** 그 날에 있는 내 할 일. 고치거나 체크하는 동안 잠근다 */
  public Optional<TodoRow> findMineForUpdate(UUID id, UUID memberId, LocalDate day) {
    return jdbcClient.sql("""
            SELECT t.id, t.series_id, t.category_id, t.content, t.start_date, t.end_date, t.repeat_days
            FROM todo t JOIN todo_category c ON c.id = t.category_id
            WHERE t.id = :id AND c.member_id = :memberId AND %s FOR UPDATE OF t""".formatted(OCCURS_ON_DAY))
        .param("id", id)
        .param("memberId", memberId)
        .param("day", day)
        .query(TodoRow.class)
        .optional();
  }

  public UUID create(UUID categoryId, String content, LocalDate startDate, LocalDate endDate, int repeatDays) {
    return jdbcClient.sql("""
            INSERT INTO todo (category_id, content, start_date, end_date, repeat_days)
            VALUES (:categoryId, :content, :startDate, CAST(:endDate AS date), :repeatDays) RETURNING id""")
        .param("categoryId", categoryId)
        .param("content", content)
        .param("startDate", startDate)
        .param("endDate", endDate)
        .param("repeatDays", repeatDays)
        .query(UUID.class)
        .single();
  }

  public void update(TodoRow todo) {
    jdbcClient.sql("""
            UPDATE todo SET category_id = :categoryId, content = :content, start_date = :startDate, end_date = CAST(:endDate AS date),
              repeat_days = :repeatDays WHERE id = :id""")
        .param("categoryId", todo.categoryId())
        .param("content", todo.content())
        .param("startDate", todo.startDate())
        .param("endDate", todo.endDate())
        .param("repeatDays", todo.repeatDays())
        .param("id", todo.id())
        .update();
  }

  /** 새로 나눈 할 일을 같은 묶음에 넣고 day부터의 기록을 옮긴다. 목록의 자리도 그대로 둔다 */
  public void moveRecords(UUID fromId, UUID toId, LocalDate day) {
    jdbcClient.sql("UPDATE todo t SET series_id = f.series_id, created_at = f.created_at FROM todo f WHERE f.id = :fromId AND t.id = :toId")
        .param("fromId", fromId)
        .param("toId", toId)
        .update();
    for (String table : List.of("todo_done", "todo_skip")) {
      jdbcClient.sql("UPDATE " + table + " SET todo_id = :toId WHERE todo_id = :fromId AND day >= :day")
          .param("fromId", fromId)
          .param("toId", toId)
          .param("day", day)
          .update();
    }
  }

  public void moveDone(UUID id, LocalDate day) {
    jdbcClient.sql("UPDATE todo_done SET day = :day WHERE todo_id = :id").param("day", day).param("id", id).update();
  }

  public void clearSkips(UUID id) {
    jdbcClient.sql("DELETE FROM todo_skip WHERE todo_id = :id").param("id", id).update();
  }

  /** 규칙이 바뀌어 할 일이 없어진 날의 완료를 지운다 */
  public void deleteStrayDone(UUID id) {
    jdbcClient.sql("DELETE FROM todo_done d USING todo t WHERE t.id = :id AND d.todo_id = t.id AND NOT " + OCCURS.formatted("d.day"))
        .param("id", id)
        .update();
  }

  public void skip(UUID id, LocalDate day) {
    jdbcClient.sql("INSERT INTO todo_skip (todo_id, day) VALUES (:id, :day) ON CONFLICT DO NOTHING").param("id", id).param("day", day).update();
  }

  public void delete(UUID id) {
    jdbcClient.sql("DELETE FROM todo WHERE id = :id").param("id", id).update();
  }

  /** 같은 반복에서 나뉜 것까지 day부터 모두 지운다. 그 전의 날과 완료는 남긴다 */
  public void deleteFollowing(UUID seriesId, LocalDate day) {
    for (String sql : List.of(
        "DELETE FROM todo WHERE series_id = :seriesId AND start_date >= :day",
        "UPDATE todo SET end_date = CAST(:day AS date) - 1 WHERE series_id = :seriesId AND (end_date IS NULL OR end_date >= :day)",
        // 끝낸 뒤에 지워야 동시에 체크한 완료가 남지 않는다
        "DELETE FROM todo_done d USING todo t WHERE t.series_id = :seriesId AND d.todo_id = t.id AND d.day >= :day")) {
      jdbcClient.sql(sql).param("seriesId", seriesId).param("day", day).update();
    }
  }

  public void complete(UUID id, LocalDate day) {
    jdbcClient.sql("INSERT INTO todo_done (todo_id, day) VALUES (:id, :day) ON CONFLICT DO NOTHING").param("id", id).param("day", day).update();
  }

  public void reopen(UUID id, LocalDate day) {
    jdbcClient.sql("DELETE FROM todo_done WHERE todo_id = :id AND day = :day").param("id", id).param("day", day).update();
  }
}
