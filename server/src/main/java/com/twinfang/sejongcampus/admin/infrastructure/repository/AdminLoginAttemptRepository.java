package com.twinfang.sejongcampus.admin.infrastructure.repository;

import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class AdminLoginAttemptRepository {

  private final JdbcClient jdbcClient;

  /**
   * 시도를 한 번 세고 그 횟수를 돌려준다. 마지막 시도가 expiredBefore보다 오래됐으면 1부터 다시 센다.
   * 한도를 넘은 뒤에는 시각을 그대로 둬 차단 시간이 늘어나지 않게 한다.
   */
  public int increase(String address, int limit, Instant expiredBefore) {
    return jdbcClient.sql("""
            INSERT INTO admin_login_attempt AS a (address, attempt_count, last_attempted_at) VALUES (:address, 1, now())
            ON CONFLICT (address) DO UPDATE SET
              attempt_count = CASE WHEN a.last_attempted_at < :expiredBefore THEN 1
                ELSE LEAST(a.attempt_count, :limit) + 1 END,
              last_attempted_at = CASE WHEN a.last_attempted_at >= :expiredBefore AND a.attempt_count >= :limit
                THEN a.last_attempted_at ELSE now() END
            RETURNING attempt_count""")
        .param("address", address)
        .param("limit", limit)
        .param("expiredBefore", OffsetDateTime.ofInstant(expiredBefore, ZoneOffset.UTC))
        .query(Integer.class)
        .single();
  }

  public void delete(String address) {
    jdbcClient.sql("DELETE FROM admin_login_attempt WHERE address = :address").param("address", address).update();
  }
}
