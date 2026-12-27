package com.twinfang.sejongcampus.feed.infrastructure.repository;

import com.twinfang.sejongcampus.feed.application.dto.response.FeedMemberResponse;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 채팅으로 보낸 글과 스토리를 읽는다 */
@Repository
@RequiredArgsConstructor
public class FeedShareRepository {

  private static final int PREVIEW_LENGTH = 100;

  private final JdbcClient jdbcClient;
  private final FeedAuthorSql authorSql;

  public record Card(UUID id, FeedMemberResponse author, String content) {
  }

  public List<Card> findVisible(FeedTarget target, Collection<UUID> ids, UUID viewerId) {
    String alias = alias(target);
    return jdbcClient.sql("SELECT %1$s.id, left(%1$s.content, :length) AS content, ".formatted(alias) + FeedAuthorSql.columns(alias)
            + fromVisible(target) + " AND " + alias + ".id IN (:ids)")
        .param("length", PREVIEW_LENGTH)
        .param("ids", ids)
        .param("viewerId", viewerId)
        .query((rs, row) -> new Card(rs.getObject("id", UUID.class), authorSql.read(rs), rs.getString("content")))
        .list();
  }

  /** 이 가운데 볼 수 있는 회원. 사람이 많은 방에서 한 사람씩 묻지 않게 보는 회원의 자리에 회원 표를 넣는다 */
  public List<UUID> findViewers(FeedTarget target, UUID id, Collection<UUID> memberIds) {
    return jdbcClient.sql("SELECT viewer.id FROM member viewer WHERE viewer.id IN (:memberIds) AND EXISTS (SELECT 1"
            + fromVisible(target).replace(":viewerId", "viewer.id") + " AND " + alias(target) + ".id = :id)")
        .param("memberIds", memberIds)
        .param("id", id)
        .query(UUID.class)
        .list();
  }

  private String fromVisible(FeedTarget target) {
    String alias = alias(target);
    return " FROM " + target.getTable() + " " + alias + FeedAuthorSql.join(alias) + "WHERE " + (target == FeedTarget.STORY ? FeedVisibility.STORY : FeedVisibility.POST);
  }

  // FeedVisibility가 정한 별칭
  private String alias(FeedTarget target) {
    return target == FeedTarget.STORY ? "s" : "p";
  }
}
