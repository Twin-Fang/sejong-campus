package com.twinfang.sejongcampus.notification.infrastructure.repository;

import com.twinfang.sejongcampus.notification.core.DevicePlatform;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class PushDeviceRepository {

  private final JdbcClient jdbcClient;

  // 같은 기기에서 다른 학생이 로그인하면 주인을 바꾼다
  public void save(UUID memberId, String token, DevicePlatform platform) {
    jdbcClient.sql("""
            INSERT INTO push_device (token, member_id, platform, updated_at) VALUES (:token, :memberId, :platform, now())
            ON CONFLICT (token) DO UPDATE
              SET member_id = EXCLUDED.member_id, platform = EXCLUDED.platform, updated_at = EXCLUDED.updated_at""")
        .param("token", token)
        .param("memberId", memberId)
        .param("platform", platform.name())
        .update();
  }

  public List<String> findTokens(UUID memberId) {
    return jdbcClient.sql("SELECT token FROM push_device WHERE member_id = :memberId")
        .param("memberId", memberId)
        .query(String.class)
        .list();
  }

  public void delete(Collection<String> tokens) {
    jdbcClient.sql("DELETE FROM push_device WHERE token IN (:tokens)").param("tokens", tokens).update();
  }
}
