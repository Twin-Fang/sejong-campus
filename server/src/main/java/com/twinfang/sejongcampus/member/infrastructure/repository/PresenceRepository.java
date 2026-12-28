package com.twinfang.sejongcampus.member.infrastructure.repository;

import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class PresenceRepository {

  private final JdbcClient jdbcClient;

  // 채팅 연결은 탈퇴한 뒤에도 잠시 남아 있을 수 있어 회원이 있을 때만 저장한다
  public void save(UUID memberId) {
    jdbcClient.sql("""
            INSERT INTO member_presence (member_id, last_seen_at) SELECT id, now() FROM member WHERE id = :memberId
            ON CONFLICT (member_id) DO UPDATE SET last_seen_at = excluded.last_seen_at""")
        .param("memberId", memberId)
        .update();
  }
}
