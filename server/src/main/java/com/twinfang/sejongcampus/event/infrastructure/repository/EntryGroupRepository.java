package com.twinfang.sejongcampus.event.infrastructure.repository;

import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 학생회처럼 동아리가 아닌 단체와 맡은 사람 */
@Repository
@RequiredArgsConstructor
public class EntryGroupRepository {

  private final JdbcClient jdbcClient;

  public record GroupRow(UUID id, String name) {
  }

  public record GroupManagerRow(UUID groupId, UUID memberId, String studentId, String name, String major) {
  }

  public List<GroupRow> findAll() {
    return jdbcClient.sql("SELECT id, name FROM entry_group ORDER BY name").query(GroupRow.class).list();
  }

  public List<GroupManagerRow> findManagers() {
    return jdbcClient.sql("""
            SELECT g.group_id, m.id AS member_id, m.student_id, m.name, m.major
            FROM entry_group_manager g JOIN member m ON m.id = g.member_id ORDER BY m.student_id""")
        .query(GroupManagerRow.class).list();
  }

  public List<GroupRow> findManaged(UUID memberId) {
    return jdbcClient.sql("""
            SELECT g.id, g.name FROM entry_group_manager m JOIN entry_group g ON g.id = m.group_id
            WHERE m.member_id = :memberId ORDER BY g.name""")
        .param("memberId", memberId)
        .query(GroupRow.class).list();
  }

  public boolean isManager(UUID groupId, UUID memberId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM entry_group_manager WHERE group_id = :groupId AND member_id = :memberId)")
        .param("groupId", groupId).param("memberId", memberId)
        .query(Boolean.class).single();
  }

  public UUID create(String name) {
    return jdbcClient.sql("INSERT INTO entry_group (name) VALUES (:name) RETURNING id").param("name", name).query(UUID.class).single();
  }

  /** 없는 단체면 false다 */
  public boolean rename(UUID id, String name) {
    return jdbcClient.sql("UPDATE entry_group SET name = :name WHERE id = :id").param("id", id).param("name", name).update() > 0;
  }

  public String getName(UUID id) {
    return jdbcClient.sql("SELECT name FROM entry_group WHERE id = :id").param("id", id).query(String.class).optional().orElse(null);
  }

  public void addManager(UUID groupId, UUID memberId) {
    jdbcClient.sql("INSERT INTO entry_group_manager (group_id, member_id) VALUES (:groupId, :memberId) ON CONFLICT DO NOTHING")
        .param("groupId", groupId).param("memberId", memberId)
        .update();
  }

  public boolean removeManager(UUID groupId, UUID memberId) {
    return jdbcClient.sql("DELETE FROM entry_group_manager WHERE group_id = :groupId AND member_id = :memberId")
        .param("groupId", groupId).param("memberId", memberId)
        .update() > 0;
  }
}
