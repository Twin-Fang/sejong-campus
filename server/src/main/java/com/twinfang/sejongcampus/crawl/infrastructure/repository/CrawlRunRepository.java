package com.twinfang.sejongcampus.crawl.infrastructure.repository;

import java.time.Instant;
import java.time.OffsetDateTime;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class CrawlRunRepository {

  private final JdbcClient jdbcClient;

  public Instant findLatestFinishedAt() {
    return jdbcClient.sql("SELECT finished_at FROM crawl_run ORDER BY id DESC LIMIT 1")
        .query(OffsetDateTime.class)
        .optional()
        .map(OffsetDateTime::toInstant)
        .orElse(null);
  }

  public void insert() {
    jdbcClient.sql("INSERT INTO crawl_run (finished_at) VALUES (now())").update();
  }
}
