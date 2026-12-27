package com.twinfang.sejongcampus.friend.infrastructure.repository;

import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class FriendSearchCountRepository {

  private final JdbcClient jdbcClient;

  public record SearchCount(int dayCount, int minuteCount) {
  }

  /** 한 번 더하고 이번 것까지 센 수를 준다. 날이나 분이 바뀌면 처음부터 센다 */
  public SearchCount increase(UUID memberId, LocalDate day, Instant minute) {
    return jdbcClient.sql("""
            INSERT INTO friend_search_count AS c (member_id, day, day_count, minute, minute_count) VALUES (:memberId, :day, 1, :minute, 1)
            ON CONFLICT (member_id) DO UPDATE SET day = excluded.day, minute = excluded.minute,
              day_count = CASE WHEN c.day = excluded.day THEN c.day_count + 1 ELSE 1 END,
              minute_count = CASE WHEN c.minute = excluded.minute THEN c.minute_count + 1 ELSE 1 END
            RETURNING day_count, minute_count""")
        .param("memberId", memberId)
        .param("day", day)
        .param("minute", Timestamp.from(minute))
        .query(SearchCount.class)
        .single();
  }
}
