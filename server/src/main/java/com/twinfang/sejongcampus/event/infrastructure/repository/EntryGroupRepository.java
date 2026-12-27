package com.twinfang.sejongcampus.event.infrastructure.repository;

import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 학생회처럼 동아리가 아닌 단체와 맡은 사람. 관리자가 공식 계정에서 만들고 바꾼다 */
@Repository
@RequiredArgsConstructor
public class EntryGroupRepository {

  private final JdbcClient jdbcClient;

  public record GroupRow(UUID id, String name) {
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
}
