package com.twinfang.sejongcampus.friend.infrastructure.repository;

import java.sql.Timestamp;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** QR에 담는 코드 */
@Repository
@RequiredArgsConstructor
public class FriendCodeRepository {

  private final JdbcClient jdbcClient;

  public void create(String code, UUID memberId, Instant expiresAt) {
    jdbcClient.sql("INSERT INTO friend_code (code, member_id, expires_at) VALUES (:code, :memberId, :expiresAt)")
        .param("code", code)
        .param("memberId", memberId)
        .param("expiresAt", Timestamp.from(expiresAt))
        .update();
  }

  public void deleteExpired() {
    jdbcClient.sql("DELETE FROM friend_code WHERE expires_at <= now()").update();
  }

  public Optional<UUID> findOwner(String code) {
    return jdbcClient.sql("SELECT member_id FROM friend_code WHERE code = :code AND expires_at > now()")
        .param("code", code)
        .query(UUID.class)
        .optional();
  }
}
