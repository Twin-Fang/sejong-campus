package com.twinfang.sejongcampus.schoolpage.infrastructure.repository;

import com.twinfang.sejongcampus.schoolpage.application.dto.request.SchoolPageRequest;
import com.twinfang.sejongcampus.schoolpage.application.dto.response.SchoolPageCollectedResponse;
import java.util.Arrays;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// vector 타입은 JPA 기본 매핑이 없어 SQL로 직접 다룬다
@Repository
@RequiredArgsConstructor
public class SchoolPageRepository {

  private final JdbcClient jdbcClient;

  public record MatchedPage(String url, String title, String content) {
  }

  public List<SchoolPageCollectedResponse> findCollected() {
    return jdbcClient.sql("SELECT url, min(collected_at) AS collected_at FROM school_page_chunk GROUP BY url")
        .query((row, number) -> new SchoolPageCollectedResponse(row.getString("url"),
            row.getTimestamp("collected_at").toInstant()))
        .list();
  }

  public void deleteByUrlOrCollectedBefore(String url, int days) {
    jdbcClient.sql("DELETE FROM school_page_chunk WHERE url = :url OR collected_at < now() - make_interval(days => :days)")
        .param("url", url)
        .param("days", days)
        .update();
  }

  public void deleteAll() {
    jdbcClient.sql("DELETE FROM school_page_chunk").update();
  }

  public void insert(SchoolPageRequest page) {
    for (int index = 0; index < page.chunks().size(); index++) {
      jdbcClient.sql("""
              INSERT INTO school_page_chunk (url, chunk_index, title, content, embedding)
              VALUES (:url, :index, :title, :content, CAST(:embedding AS vector))""")
          .param("url", page.url())
          .param("index", index)
          .param("title", page.title())
          .param("content", page.chunks().get(index).content())
          .param("embedding", Arrays.toString(page.chunks().get(index).embedding()))
          .update();
    }
  }

  // 한 쪽에서 여러 조각이 걸리면 한 자료로 묶는다. 가까운 순서다
  public List<MatchedPage> findNearest(float[] question, int limit) {
    return jdbcClient.sql("""
            WITH nearest AS (
              SELECT url, title, chunk_index, content, embedding <=> CAST(:question AS vector) AS distance
              FROM school_page_chunk ORDER BY distance LIMIT :limit
            )
            SELECT url, title, string_agg(content, chr(10) || '...' || chr(10) ORDER BY chunk_index) AS content
            FROM nearest GROUP BY url, title ORDER BY min(distance)""")
        .param("question", Arrays.toString(question))
        .param("limit", limit)
        .query(MatchedPage.class)
        .list();
  }
}
