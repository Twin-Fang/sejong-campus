package com.twinfang.sejongcampus.community.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.AdminBoardResponse;
import com.twinfang.sejongcampus.community.core.BoardSpace;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 관리자의 게시판 관리. 학생이 읽는 게시판은 CommunityPostRepository에 있다
@Repository
@RequiredArgsConstructor
public class CommunityBoardRepository {

  private final JdbcClient jdbcClient;

  public List<AdminBoardResponse> findAll() {
    return jdbcClient.sql("""
            SELECT b.id, b.name, b.description, b.hidden, b.space, b.topic,
              (SELECT count(*) FROM community_post p WHERE p.board_id = b.id) AS post_count
            FROM community_board b ORDER BY b.sort_order, b.name""")
        .query(AdminBoardResponse.class)
        .list();
  }

  // 새내기 공간의 게시판은 그해에 입학한 학번만 글을 쓴다. 공간만 정하면 주제는 이름과 같다
  public UUID create(String name, String description, BoardSpace space, String topic) {
    return jdbcClient.sql("""
            INSERT INTO community_board (name, description, sort_order, space, topic, freshman_only)
            SELECT :name, :description, coalesce(max(sort_order), 0) + 1, :space,
              coalesce(:topic, CASE WHEN CAST(:space AS text) IS NOT NULL THEN :name END), coalesce(:space = 'FRESHMAN', false)
            FROM community_board RETURNING id""")
        .param("name", name)
        .param("description", description)
        .param("space", space == null ? null : space.name())
        .param("topic", topic)
        .query(UUID.class)
        .single();
  }

  // 공간을 모르는 화면에서 고쳐도 있던 공간과 주제가 지워지지 않게 비어 있으면 그대로 둔다
  public boolean update(UUID boardId, String name, String description, BoardSpace space, String topic) {
    return jdbcClient.sql("""
            UPDATE community_board SET name = :name, description = :description, space = coalesce(:space, space),
              topic = coalesce(:topic, topic, CASE WHEN CAST(:space AS text) IS NOT NULL THEN :name END),
              freshman_only = coalesce(:space = 'FRESHMAN', freshman_only)
            WHERE id = :boardId""")
        .param("name", name)
        .param("description", description)
        .param("space", space == null ? null : space.name())
        .param("topic", topic)
        .param("boardId", boardId)
        .update() > 0;
  }

  public boolean setHidden(UUID boardId, boolean hidden) {
    return jdbcClient.sql("UPDATE community_board SET hidden = :hidden WHERE id = :boardId")
        .param("hidden", hidden)
        .param("boardId", boardId)
        .update() > 0;
  }

  public void setOrder(UUID boardId, int order) {
    jdbcClient.sql("UPDATE community_board SET sort_order = :order WHERE id = :boardId")
        .param("order", order)
        .param("boardId", boardId)
        .update();
  }

  public boolean delete(UUID boardId) {
    return jdbcClient.sql("DELETE FROM community_board WHERE id = :boardId").param("boardId", boardId).update() > 0;
  }
}
