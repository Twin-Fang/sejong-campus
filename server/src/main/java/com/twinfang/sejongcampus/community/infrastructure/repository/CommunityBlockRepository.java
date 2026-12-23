package com.twinfang.sejongcampus.community.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.BlockResponse;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class CommunityBlockRepository {

  private final JdbcClient jdbcClient;

  public void create(UUID memberId, UUID blockedMemberId, AuthorDisplay display) {
    jdbcClient.sql("""
            INSERT INTO community_block (member_id, blocked_member_id, author_display)
            VALUES (:memberId, :blockedMemberId, :authorDisplay) ON CONFLICT DO NOTHING""")
        .param("memberId", memberId)
        .param("blockedMemberId", blockedMemberId)
        .param("authorDisplay", display.name())
        .update();
  }

  // 차단할 때 보이던 만큼만 이름을 보여 준다. 탈퇴한 학생은 보여 줄 이름이 없어 익명 차단만 남는다
  public List<BlockResponse> findAll(UUID memberId) {
    return jdbcClient.sql("""
            SELECT k.id, k.author_display, k.created_at, m.student_id, m.major, m.name
            FROM community_block k LEFT JOIN member m ON m.id = k.blocked_member_id
            WHERE k.member_id = :memberId AND (k.anonymous OR m.id IS NOT NULL)
            ORDER BY k.created_at DESC, k.id""")
        .param("memberId", memberId)
        .query((rs, row) -> new BlockResponse(rs.getObject("id", UUID.class),
            AuthorDisplay.valueOf(rs.getString("author_display"))
                .label(rs.getString("student_id"), rs.getString("major"), rs.getString("name"), null),
            rs.getTimestamp("created_at").toInstant()))
        .list();
  }

  public void delete(UUID memberId, UUID blockId) {
    jdbcClient.sql("DELETE FROM community_block WHERE id = :blockId AND member_id = :memberId")
        .param("blockId", blockId)
        .param("memberId", memberId)
        .update();
  }
}
