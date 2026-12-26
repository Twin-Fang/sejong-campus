package com.twinfang.sejongcampus.emoticon.infrastructure.repository;

import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 학생이 받은 묶음 */
@Repository
@RequiredArgsConstructor
public class ReceivedPackRepository {

  private final JdbcClient jdbcClient;

  /** 이미 받았으면 그대로 둔다. 새로 받은 것은 맨 뒤에 넣는다 */
  public void add(UUID memberId, UUID packId) {
    jdbcClient.sql("""
            INSERT INTO member_emoticon_pack (member_id, pack_id, sort_order)
            SELECT :memberId, :packId, coalesce(max(sort_order) + 1, 0) FROM member_emoticon_pack WHERE member_id = :memberId
            ON CONFLICT DO NOTHING""")
        .param("memberId", memberId)
        .param("packId", packId)
        .update();
  }

  public void remove(UUID memberId, UUID packId) {
    jdbcClient.sql("DELETE FROM member_emoticon_pack WHERE member_id = :memberId AND pack_id = :packId")
        .param("memberId", memberId)
        .param("packId", packId)
        .update();
  }

  public void move(UUID memberId, UUID packId, int sortOrder) {
    jdbcClient.sql("UPDATE member_emoticon_pack SET sort_order = :sortOrder WHERE member_id = :memberId AND pack_id = :packId")
        .param("sortOrder", sortOrder)
        .param("memberId", memberId)
        .param("packId", packId)
        .update();
  }

  /** 내가 정한 순서대로 준다 */
  public List<UUID> findPackIds(UUID memberId) {
    return jdbcClient.sql("SELECT pack_id FROM member_emoticon_pack WHERE member_id = :memberId ORDER BY sort_order, created_at")
        .param("memberId", memberId)
        .query(UUID.class)
        .list();
  }

  /** 묶음마다 받은 학생 수. 아무도 받지 않은 묶음은 없다 */
  public Map<UUID, Integer> count(Collection<UUID> packIds) {
    if (packIds.isEmpty()) {
      return Map.of();
    }
    return jdbcClient.sql("SELECT pack_id, count(*) AS received FROM member_emoticon_pack WHERE pack_id IN (:packIds) GROUP BY pack_id")
        .param("packIds", packIds)
        .query((rs, row) -> Map.entry(rs.getObject("pack_id", UUID.class), rs.getInt("received")))
        .list()
        .stream()
        .collect(Collectors.toMap(Map.Entry::getKey, Map.Entry::getValue));
  }
}
