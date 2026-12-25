package com.twinfang.sejongcampus.credit.infrastructure.repository;

import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import java.time.OffsetDateTime;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 같은 학생의 보상은 지갑 행을 잠근 뒤에 읽고 써야 동시에 받아도 한도를 넘지 않는다
@Repository
@RequiredArgsConstructor
public class CreditRewardRepository {

  private final JdbcClient jdbcClient;

  // 같은 일로 이미 받았으면 false다
  public boolean record(UUID memberId, CreditHistoryType type, String key, int amount) {
    return jdbcClient.sql("""
            INSERT INTO credit_reward (member_id, reward_key, type, amount) VALUES (:memberId, :key, :type, :amount)
            ON CONFLICT DO NOTHING""")
        .param("memberId", memberId)
        .param("key", key)
        .param("type", type.name())
        .param("amount", amount)
        .update() == 1;
  }

  public int sumSince(UUID memberId, CreditHistoryType type, OffsetDateTime since) {
    return jdbcClient.sql("""
            SELECT coalesce(sum(amount), 0) FROM credit_reward
            WHERE member_id = :memberId AND type = :type AND created_at >= :since""")
        .param("memberId", memberId)
        .param("type", type.name())
        .param("since", since)
        .query(Integer.class)
        .single();
  }

  // 회수할 양을 돌려주고 0으로 바꾼다. 줄은 남겨서 다시 받지 못하게 한다
  public int cancel(UUID memberId, String key) {
    int amount = jdbcClient.sql("SELECT amount FROM credit_reward WHERE member_id = :memberId AND reward_key = :key")
        .param("memberId", memberId)
        .param("key", key)
        .query(Integer.class)
        .optional()
        .orElse(0);
    jdbcClient.sql("UPDATE credit_reward SET amount = 0 WHERE member_id = :memberId AND reward_key = :key")
        .param("memberId", memberId)
        .param("key", key)
        .update();
    return amount;
  }

  /** key가 prefix로 시작하는 보상을 모두 cancel처럼 회수한다 */
  public int cancelAll(UUID memberId, String prefix) {
    return jdbcClient.sql("SELECT reward_key FROM credit_reward WHERE member_id = :memberId AND starts_with(reward_key, :prefix) AND amount > 0")
        .param("memberId", memberId)
        .param("prefix", prefix)
        .query(String.class)
        .list().stream()
        .mapToInt(key -> cancel(memberId, key))
        .sum();
  }
}
