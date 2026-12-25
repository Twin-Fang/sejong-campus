package com.twinfang.sejongcampus.auth.infrastructure.repository;

import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class SchoolCredentialRepository {

  public record Encrypted(byte[] ciphertext, byte[] nonce) {
  }

  private final JdbcClient jdbcClient;

  public Optional<Encrypted> find(UUID memberId) {
    return jdbcClient.sql("SELECT ciphertext, nonce FROM school_credential WHERE member_id = :memberId")
        .param("memberId", memberId)
        .query((row, index) -> new Encrypted(row.getBytes("ciphertext"), row.getBytes("nonce")))
        .optional();
  }

  public void save(UUID memberId, Encrypted encrypted) {
    jdbcClient.sql("""
            INSERT INTO school_credential (member_id, ciphertext, nonce, updated_at)
            VALUES (:memberId, :ciphertext, :nonce, now())
            ON CONFLICT (member_id)
              DO UPDATE SET ciphertext = excluded.ciphertext, nonce = excluded.nonce, updated_at = excluded.updated_at""")
        .param("memberId", memberId)
        .param("ciphertext", encrypted.ciphertext())
        .param("nonce", encrypted.nonce())
        .update();
  }

  // 그사이 새로 로그인해 바뀐 값은 지우지 않는다
  public void delete(UUID memberId, Encrypted encrypted) {
    jdbcClient.sql("DELETE FROM school_credential WHERE member_id = :memberId AND nonce = :nonce")
        .param("memberId", memberId)
        .param("nonce", encrypted.nonce())
        .update();
  }
}
