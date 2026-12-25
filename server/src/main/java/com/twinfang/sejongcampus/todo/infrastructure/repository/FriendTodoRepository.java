package com.twinfang.sejongcampus.todo.infrastructure.repository;

import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 친구에게 공개한 분류의 것만 찾는다. 친구인지는 부르는 쪽이 확인한다 */
@Repository
@RequiredArgsConstructor
public class FriendTodoRepository {

  private final JdbcClient jdbcClient;

  public record DoneCount(UUID memberId, int count) {
  }

  public record CategoryRow(UUID id, String name, int tone) {
  }

  public record DayRow(UUID id, UUID categoryId, String content, boolean done, boolean cheered) {
  }

  public List<DoneCount> countDone(Collection<UUID> memberIds, LocalDate day) {
    return jdbcClient.sql("""
            SELECT c.member_id, count(*) AS count FROM todo_category c JOIN todo t ON t.category_id = c.id JOIN todo_done d ON d.todo_id = t.id
            WHERE c.member_id IN (:memberIds) AND c.friends_visible AND d.day = :day GROUP BY c.member_id""")
        .param("memberIds", memberIds)
        .param("day", day)
        .query(DoneCount.class)
        .list();
  }

  public List<CategoryRow> findCategories(UUID ownerId) {
    return jdbcClient.sql("SELECT id, name, tone FROM todo_category WHERE member_id = :ownerId AND friends_visible ORDER BY position, id")
        .param("ownerId", ownerId)
        .query(CategoryRow.class)
        .list();
  }

  public List<DayRow> findDay(UUID ownerId, UUID viewerId, LocalDate day) {
    return jdbcClient.sql("""
            SELECT t.id, t.category_id, t.content, d.todo_id IS NOT NULL AS done,
              EXISTS (SELECT 1 FROM todo_cheer h WHERE h.todo_id = t.id AND h.day = :day AND h.member_id = :viewerId) AS cheered
            FROM todo t JOIN todo_category c ON c.id = t.category_id LEFT JOIN todo_done d ON d.todo_id = t.id AND d.day = :day
            WHERE c.member_id = :ownerId AND c.friends_visible AND %s ORDER BY t.created_at, t.id""".formatted(TodoRepository.OCCURS_ON_DAY))
        .param("ownerId", ownerId)
        .param("viewerId", viewerId)
        .param("day", day)
        .query(DayRow.class)
        .list();
  }

  /** 공개한 할 일을 그 날에 했으면 할 일의 주인. 응원을 남기는 동안 체크를 풀지 못하게 한다 */
  public Optional<UUID> findDoneOwner(UUID todoId, LocalDate day) {
    return jdbcClient.sql("""
            SELECT c.member_id FROM todo_done d JOIN todo t ON t.id = d.todo_id JOIN todo_category c ON c.id = t.category_id
            WHERE d.todo_id = :todoId AND d.day = :day AND c.friends_visible FOR KEY SHARE OF d""")
        .param("todoId", todoId)
        .param("day", day)
        .query(UUID.class)
        .optional();
  }

  /** 이미 응원했으면 false */
  public boolean cheer(UUID todoId, LocalDate day, UUID memberId) {
    return jdbcClient.sql("INSERT INTO todo_cheer (todo_id, day, member_id) VALUES (:todoId, :day, :memberId) ON CONFLICT DO NOTHING")
        .param("todoId", todoId)
        .param("day", day)
        .param("memberId", memberId)
        .update() > 0;
  }

  public void cancelCheer(UUID todoId, LocalDate day, UUID memberId) {
    jdbcClient.sql("DELETE FROM todo_cheer WHERE todo_id = :todoId AND day = :day AND member_id = :memberId")
        .param("todoId", todoId)
        .param("day", day)
        .param("memberId", memberId)
        .update();
  }
}
