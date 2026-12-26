package com.twinfang.sejongcampus.shop.infrastructure.repository;

import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class ShopSearchCountRepository {

  private final JdbcClient jdbcClient;

  public record SearchCount(int dayCount, int minuteCount) {
  }

  /** amount만큼 더하고 이번 것까지 센 수를 준다. 날이나 분이 바뀌면 처음부터 센다 */
  public SearchCount increase(UUID memberId, int amount, LocalDate day, Instant minute) {
    return jdbcClient.sql("""
            INSERT INTO shop_search_count AS c (member_id, day, day_count, minute, minute_count) VALUES (:memberId, :day, :amount, :minute, :amount)
            ON CONFLICT (member_id) DO UPDATE SET day = excluded.day, minute = excluded.minute,
              day_count = excluded.day_count + CASE WHEN c.day = excluded.day THEN c.day_count ELSE 0 END,
              minute_count = excluded.minute_count + CASE WHEN c.minute = excluded.minute THEN c.minute_count ELSE 0 END
            RETURNING day_count, minute_count""")
        .param("memberId", memberId).param("amount", amount).param("day", day).param("minute", Timestamp.from(minute))
        .query(SearchCount.class).single();
  }
}
