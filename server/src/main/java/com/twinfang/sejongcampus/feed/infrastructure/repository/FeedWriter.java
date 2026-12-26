package com.twinfang.sejongcampus.feed.infrastructure.repository;

import com.twinfang.sejongcampus.feed.core.FeedAudience;
import java.sql.Types;
import java.util.UUID;
import org.springframework.jdbc.core.simple.JdbcClient;

/** 올리는 사람. 단체로 올리면 memberId를 비우고 실제로 올린 학생을 postedBy에 적는다 */
public record FeedWriter(UUID memberId, UUID accountId, UUID postedBy) {

  static final String COLUMNS = " member_id, account_id, posted_by ";
  static final String VALUES = " :memberId, :accountId, :postedBy ";

  public static FeedWriter of(UUID memberId, UUID accountId) {
    return accountId == null ? new FeedWriter(memberId, null, null) : new FeedWriter(null, accountId, memberId);
  }

  /** 단체의 글과 스토리는 늘 모두에게 보인다 */
  public static FeedAudience audienceOf(UUID accountId, FeedAudience requested) {
    return accountId == null ? requested : FeedAudience.ALL;
  }

  JdbcClient.StatementSpec bind(JdbcClient.StatementSpec sql) {
    return sql.param("memberId", memberId, Types.OTHER).param("accountId", accountId, Types.OTHER).param("postedBy", postedBy, Types.OTHER);
  }
}
