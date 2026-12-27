package com.twinfang.sejongcampus.todo.infrastructure.repository;

import com.twinfang.sejongcampus.todo.application.dto.response.TodoCategoryResponse;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class TodoCategoryRepository {

  private final JdbcClient jdbcClient;

  /** 처음 만들었을 때만 true. 동시에 열어도 한 번만 true다 */
  public boolean createSetting(UUID memberId) {
    return jdbcClient.sql("INSERT INTO todo_setting (member_id) SELECT id FROM member WHERE id = :memberId ON CONFLICT DO NOTHING")
        .param("memberId", memberId)
        .update() > 0;
  }

  /** 집현캠퍼스 마감을 볼지. 회원이 없으면 비어 있다 */
  public Optional<Boolean> findShowDeadlines(UUID memberId) {
    return jdbcClient.sql("SELECT show_deadlines FROM todo_setting WHERE member_id = :memberId")
        .param("memberId", memberId)
        .query(Boolean.class)
        .optional();
  }

  public void updateShowDeadlines(UUID memberId, boolean showDeadlines) {
    jdbcClient.sql("UPDATE todo_setting SET show_deadlines = :showDeadlines WHERE member_id = :memberId")
        .param("showDeadlines", showDeadlines)
        .param("memberId", memberId)
        .update();
  }

  /** 분류의 수와 순서를 바꾸는 동안 같은 회원의 다른 요청을 기다리게 한다 */
  public void lock(UUID memberId) {
    jdbcClient.sql("SELECT member_id FROM todo_setting WHERE member_id = :memberId FOR UPDATE")
        .param("memberId", memberId)
        .query(UUID.class)
        .optional();
  }

  public List<TodoCategoryResponse> findAll(UUID memberId) {
    return jdbcClient.sql("SELECT id, name, tone, friends_visible FROM todo_category WHERE member_id = :memberId ORDER BY position, id")
        .param("memberId", memberId)
        .query(TodoCategoryResponse.class)
        .list();
  }

  /** 내 분류인지 보고, 할 일을 넣는 동안 지워지지 않게 한다 */
  public boolean holdMine(UUID id, UUID memberId) {
    return jdbcClient.sql("SELECT id FROM todo_category WHERE id = :id AND member_id = :memberId FOR KEY SHARE")
        .param("id", id)
        .param("memberId", memberId)
        .query(UUID.class)
        .optional().isPresent();
  }

  public UUID create(UUID memberId, String name, int tone, boolean friendsVisible) {
    return jdbcClient.sql("""
            INSERT INTO todo_category (member_id, name, tone, friends_visible, position)
            VALUES (:memberId, :name, :tone, :friendsVisible,
              (SELECT COALESCE(max(position) + 1, 0) FROM todo_category WHERE member_id = :memberId))
            RETURNING id""")
        .param("memberId", memberId)
        .param("name", name)
        .param("tone", tone)
        .param("friendsVisible", friendsVisible)
        .query(UUID.class)
        .single();
  }

  public boolean update(UUID id, UUID memberId, String name, int tone, boolean friendsVisible) {
    return jdbcClient.sql("""
            UPDATE todo_category SET name = :name, tone = :tone, friends_visible = :friendsVisible
            WHERE id = :id AND member_id = :memberId""")
        .param("name", name)
        .param("tone", tone)
        .param("friendsVisible", friendsVisible)
        .param("id", id)
        .param("memberId", memberId)
        .update() > 0;
  }

  public void updatePosition(UUID id, int position) {
    jdbcClient.sql("UPDATE todo_category SET position = :position WHERE id = :id").param("position", position).param("id", id).update();
  }

  public void delete(UUID id) {
    jdbcClient.sql("DELETE FROM todo_category WHERE id = :id").param("id", id).update();
  }
}
