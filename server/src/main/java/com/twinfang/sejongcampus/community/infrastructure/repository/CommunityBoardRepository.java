package com.twinfang.sejongcampus.community.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.AdminBoardResponse;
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
            SELECT b.id, b.name, b.description, b.hidden,
              (SELECT count(*) FROM community_post p WHERE p.board_id = b.id) AS post_count
            FROM community_board b ORDER BY b.sort_order, b.name""")
        .query(AdminBoardResponse.class)
        .list();
  }

  public UUID create(String name, String description) {
    return jdbcClient.sql("""
            INSERT INTO community_board (name, description, sort_order)
            SELECT :name, :description, coalesce(max(sort_order), 0) + 1 FROM community_board RETURNING id""")
        .param("name", name)
        .param("description", description)
        .query(UUID.class)
        .single();
  }

  public boolean update(UUID boardId, String name, String description) {
    return jdbcClient.sql("UPDATE community_board SET name = :name, description = :description WHERE id = :boardId")
        .param("name", name)
        .param("description", description)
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
