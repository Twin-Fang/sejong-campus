package com.twinfang.sejongcampus.adminalert.infrastructure.repository;

import java.time.Duration;
import java.util.OptionalInt;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

@Repository
@RequiredArgsConstructor
public class AlertCooldownRepository {

  private final JdbcClient jdbcClient;

  private record Cooldown(boolean over, int skipped) {
  }

  /** 지금 알려도 되면 지난번에 알린 뒤 넘긴 횟수를, 아직이면 빈 값을 준다. 서버가 둘이어도 한쪽만 알린다 */
  @Transactional
  public OptionalInt claim(String key, Duration cooldown) {
    int created = jdbcClient.sql("INSERT INTO alert_cooldown (alert_key, sent_at) VALUES (:key, now()) ON CONFLICT DO NOTHING")
        .param("key", key).update();
    if (created == 1) {
      return OptionalInt.of(0);
    }
    Cooldown last = jdbcClient.sql("""
            SELECT sent_at <= now() - make_interval(secs => :seconds) AS over, skipped
            FROM alert_cooldown WHERE alert_key = :key FOR UPDATE""")
        .param("seconds", cooldown.toSeconds()).param("key", key).query(Cooldown.class).single();
    jdbcClient.sql(last.over() ? "UPDATE alert_cooldown SET sent_at = now(), skipped = 0 WHERE alert_key = :key"
        : "UPDATE alert_cooldown SET skipped = skipped + 1 WHERE alert_key = :key").param("key", key).update();
    return last.over() ? OptionalInt.of(last.skipped()) : OptionalInt.empty();
  }
}
