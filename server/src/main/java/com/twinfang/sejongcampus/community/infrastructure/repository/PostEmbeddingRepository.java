package com.twinfang.sejongcampus.community.infrastructure.repository;

import java.util.Arrays;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// vector 타입은 JPA 기본 매핑이 없어 SQL로 직접 다룬다
@Repository
@RequiredArgsConstructor
public class PostEmbeddingRepository {

  private final JdbcClient jdbcClient;

  // failed는 이 내용을 임베딩하다 실패한 적이 있는 글이다
  public record PostText(UUID id, String title, String content, String sourceHash, boolean failed) {
  }

  // 임베딩이 없거나 그 뒤에 내용이 바뀐 글. 계속 실패하는 글이 다른 글을 막지 않게 실패한 글은 뒤에, 오래전에 실패한 것부터 둔다.
  // 만드는 사이에 모델이 바뀌어도 옛 벡터가 남지 않게 model까지 견준다. 숨긴 글과 뜻으로 찾지 않는 같이 하기의 글은 새로 임베딩하지 않는다. 글이 길면 모델이 읽는 길이(2,048토큰)를 넘어 앞부분만 쓴다
  public List<PostText> findUnembedded(String model, int limit) {
    return jdbcClient.sql("""
            SELECT t.id, t.title, t.content, t.source_hash, t.failed FROM (
              SELECT s.*, e.updated_at, e.post_id IS NOT NULL AND e.source_hash = s.source_hash AS failed
              FROM (
                SELECT d.*, md5(concat_ws('|', :model, d.title, d.content)) AS source_hash FROM (
                  SELECT p.id, p.title, p.created_at,
                    left(concat_ws(' | ', nullif(i.course, ''), nullif(l.research_field, ''), p.content), 2000) AS content
                  FROM community_post p
                  LEFT JOIN market_item i ON i.post_id = p.id
                  LEFT JOIN lab_post l ON l.post_id = p.id
                  WHERE p.deleted_at IS NULL AND NOT p.hidden
                    AND NOT EXISTS (SELECT 1 FROM gathering g WHERE g.post_id = p.id)
                ) d
              ) s
              LEFT JOIN community_post_embedding e ON e.post_id = s.id
              WHERE e.post_id IS NULL OR e.source_hash <> s.source_hash OR e.embedding IS NULL
            ) t
            ORDER BY t.failed, CASE WHEN t.failed THEN t.updated_at END, t.created_at DESC LIMIT :limit""")
        .param("model", model)
        .param("limit", limit)
        .query(PostText.class)
        .list();
  }

  // embedding이 null이면 실패한 것으로 남긴다. 임베딩하는 사이에 지운 글은 저장하지 않는다
  public void save(PostText post, float[] embedding) {
    jdbcClient.sql("""
            INSERT INTO community_post_embedding (post_id, source_hash, embedding)
            SELECT id, :sourceHash, CAST(:embedding AS vector) FROM community_post WHERE id = :postId AND deleted_at IS NULL
            ON CONFLICT (post_id) DO UPDATE
              SET source_hash = excluded.source_hash, embedding = excluded.embedding, updated_at = now()""")
        .param("postId", post.id())
        .param("sourceHash", post.sourceHash())
        .param("embedding", embedding == null ? null : Arrays.toString(embedding))
        .update();
  }

  public void deleteOfDeletedPosts() {
    jdbcClient.sql("DELETE FROM community_post_embedding e USING community_post p WHERE p.id = e.post_id AND p.deleted_at IS NOT NULL").update();
  }

  public void deleteAll() {
    jdbcClient.sql("DELETE FROM community_post_embedding").update();
  }
}
