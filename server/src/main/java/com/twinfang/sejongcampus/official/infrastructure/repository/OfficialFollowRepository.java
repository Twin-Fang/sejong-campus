package com.twinfang.sejongcampus.official.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.BlockResponse;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 학생과 공식 계정의 사이. 팔로우, 새 글 알림, 차단이다 */
@Repository
@RequiredArgsConstructor
public class OfficialFollowRepository {

  /** 팔로우할 때 새 글 알림을 함께 켤지 */
  private static final boolean NOTIFIED_ON_FOLLOW = false;

  private final JdbcClient jdbcClient;

  private record FollowerCount(UUID accountId, long count) {
  }

  public void follow(UUID accountId, UUID memberId) {
    jdbcClient.sql("INSERT INTO official_follow (account_id, member_id, notified) VALUES (:accountId, :memberId, :notified) ON CONFLICT DO NOTHING")
        .param("accountId", accountId).param("memberId", memberId).param("notified", NOTIFIED_ON_FOLLOW)
        .update();
  }

  public void unfollow(UUID accountId, UUID memberId) {
    jdbcClient.sql("DELETE FROM official_follow WHERE account_id = :accountId AND member_id = :memberId")
        .param("accountId", accountId).param("memberId", memberId)
        .update();
  }

  /** 팔로우하지 않았으면 false다 */
  public boolean changeNotified(UUID accountId, UUID memberId, boolean notified) {
    return jdbcClient.sql("UPDATE official_follow SET notified = :notified WHERE account_id = :accountId AND member_id = :memberId")
        .param("accountId", accountId).param("memberId", memberId).param("notified", notified)
        .update() > 0;
  }

  /** 팔로우했으면 새 글 알림을 켰는지를 준다 */
  public Optional<Boolean> findNotified(UUID accountId, UUID memberId) {
    return jdbcClient.sql("SELECT notified FROM official_follow WHERE account_id = :accountId AND member_id = :memberId")
        .param("accountId", accountId).param("memberId", memberId)
        .query(Boolean.class).optional();
  }

  /** 새 글 알림을 받을 학생. 올린 학생은 뺀다 */
  public List<UUID> findReceivers(UUID accountId, UUID uploaderId) {
    return jdbcClient.sql("SELECT member_id FROM official_follow WHERE account_id = :accountId AND notified AND member_id <> :uploaderId")
        .param("accountId", accountId).param("uploaderId", uploaderId)
        .query(UUID.class).list();
  }

  public long count(UUID accountId) {
    return jdbcClient.sql("SELECT count(*) FROM official_follow WHERE account_id = :accountId").param("accountId", accountId).query(Long.class).single();
  }

  public Map<UUID, Long> countAll() {
    return jdbcClient.sql("SELECT account_id, count(*) AS count FROM official_follow GROUP BY account_id")
        .query(FollowerCount.class).list().stream().collect(Collectors.toMap(FollowerCount::accountId, FollowerCount::count));
  }

  public void block(UUID accountId, UUID memberId) {
    jdbcClient.sql("INSERT INTO official_block (account_id, member_id) VALUES (:accountId, :memberId) ON CONFLICT DO NOTHING")
        .param("accountId", accountId).param("memberId", memberId)
        .update();
  }

  public List<BlockResponse> findBlocks(UUID memberId) {
    return jdbcClient.sql("""
            SELECT k.id, a.name AS author, k.created_at FROM official_block k JOIN official_account a ON a.id = k.account_id
            WHERE k.member_id = :memberId""")
        .param("memberId", memberId)
        .query(BlockResponse.class).list();
  }

  public void deleteBlock(UUID memberId, UUID blockId) {
    jdbcClient.sql("DELETE FROM official_block WHERE id = :blockId AND member_id = :memberId")
        .param("blockId", blockId).param("memberId", memberId)
        .update();
  }
}
