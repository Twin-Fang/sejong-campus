package com.twinfang.sejongcampus.mcp.infrastructure.repository;

import java.sql.Timestamp;
import java.time.Duration;
import java.time.Instant;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class McpRequestCountRepository {

  private final JdbcClient jdbcClient;

  /** 한 번 더하고 이번 것까지 센 수를 준다. window가 지나면 처음부터 센다 */
  public int increase(String key, Duration window) {
    long now = Instant.now().getEpochSecond();
    Instant start = Instant.ofEpochSecond(now - now % window.toSeconds());
    return jdbcClient.sql("""
            INSERT INTO mcp_request_count AS c (key, window_start, count) VALUES (:key, :start, 1)
            ON CONFLICT (key) DO UPDATE SET window_start = excluded.window_start,
              count = CASE WHEN c.window_start = excluded.window_start THEN c.count + 1 ELSE 1 END
            RETURNING count""")
        .param("key", key).param("start", Timestamp.from(start))
        .query(Integer.class).single();
  }
}
