package com.twinfang.sejongcampus.professor.infrastructure.repository;

import com.twinfang.sejongcampus.professor.application.dto.request.ProfessorRequest;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.util.Arrays;
import java.util.List;
import java.util.Optional;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// vector 타입은 JPA 기본 매핑이 없어 SQL로 직접 다룬다
@Repository
@RequiredArgsConstructor
public class ProfessorRepository {

  private final JdbcClient jdbcClient;

  public record MatchedProfessor(String name, String position, String department, String major, String researchField,
      String office, String degree, String homepageUrl, String sourceUrl) {
  }

  // 다시 수집하면 professor.id가 바뀌어, 상세 주소에는 출처와 이름으로 만든 값을 쓴다
  // 같은 학과 페이지에 이름이 같은 교수가 둘이면 상세는 한 명만 나온다
  private static final String SELECT_WITH_KEY = """
      SELECT * FROM (
        SELECT md5(source_url || ' ' || name) AS id, name, position, department, major, research_field, office,
          homepage_url, source_url, phdkim_url
        FROM professor
      ) p
      """;

  public record KeyedProfessor(String id, String name, String position, String department, String major,
      String researchField, String office, String homepageUrl, String sourceUrl, String phdkimUrl) {
  }

  public List<KeyedProfessor> findAll() {
    return jdbcClient.sql(SELECT_WITH_KEY + "ORDER BY name, department").query(KeyedProfessor.class).list();
  }

  public Optional<KeyedProfessor> findByKey(String id) {
    return jdbcClient.sql(SELECT_WITH_KEY + "WHERE id = :id ORDER BY office LIMIT 1")
        .param("id", id)
        .query(KeyedProfessor.class)
        .optional();
  }

  // text는 SearchText.normalize로 바꾼 글이다
  public boolean existsNameStartingWith(String text) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM professor WHERE starts_with(search_text(name), :text))")
        .param("text", text)
        .query(Boolean.class)
        .single();
  }

  // 가까운 순서다
  public List<String> findSimilarKeys(float[] embedding, double maxDistance, int limit) {
    return jdbcClient.sql("""
            SELECT md5(source_url || ' ' || name) AS professor_key FROM professor
            WHERE embedding <=> CAST(:embedding AS vector) <= :maxDistance
            GROUP BY professor_key ORDER BY min(embedding <=> CAST(:embedding AS vector)) LIMIT :limit""")
        .param("embedding", Arrays.toString(embedding))
        .param("maxDistance", maxDistance)
        .param("limit", limit)
        .query(String.class)
        .list();
  }

  public Instant findCollectedAt() {
    return jdbcClient.sql("SELECT created_at FROM professor ORDER BY created_at DESC LIMIT 1")
        .query(OffsetDateTime.class)
        .optional()
        .map(OffsetDateTime::toInstant)
        .orElse(null);
  }

  public void deleteAll() {
    jdbcClient.sql("DELETE FROM professor").update();
  }

  public void insert(ProfessorRequest professor) {
    jdbcClient.sql("""
            INSERT INTO professor (name, position, department, major, research_field, office, degree, homepage_url,
              source_url, phdkim_url, embedding)
            VALUES (:name, :position, :department, :major, :researchField, :office, :degree, :homepageUrl,
              :sourceUrl, :phdkimUrl, CAST(:embedding AS vector))""")
        .param("name", professor.name())
        .param("position", professor.position())
        .param("department", professor.department())
        .param("major", professor.major())
        .param("researchField", professor.researchField())
        .param("office", professor.office())
        .param("degree", professor.degree())
        .param("homepageUrl", professor.homepageUrl())
        .param("sourceUrl", professor.sourceUrl())
        .param("phdkimUrl", professor.phdkimUrl())
        .param("embedding", Arrays.toString(professor.embedding()))
        .update();
  }

  /**
   * 질문에 이름이 나온 교수, 뜻이 가까운 교수 nearestLimit명, 공지 조각과 함께 줄 세워 combinedLimit 안에 든 교수를 찾는다.
   * 두 글자 이름은 다른 말과 겹치기 쉬워(강원, 김정) 뒤에 "교수"가 붙을 때만 이름으로 본다.
   */
  public List<MatchedProfessor> findMatched(String question, float[] embedding, int nearestLimit, int combinedLimit) {
    return jdbcClient.sql("""
            WITH scored AS (
              SELECT p.*, p.embedding <=> CAST(:embedding AS vector) AS distance,
                position(replace(lower(p.name), ' ', '') || CASE WHEN length(p.name) <= 2 THEN '교수' ELSE '' END
                  IN replace(lower(:question), ' ', '')) > 0 AS named
              FROM professor p
            ), nearest AS (
              SELECT id FROM scored ORDER BY distance LIMIT :nearestLimit
            ), combined AS (
              SELECT id, distance FROM scored
              UNION ALL
              SELECT NULL, embedding <=> CAST(:embedding AS vector) FROM notice_chunk
              ORDER BY distance LIMIT :combinedLimit
            )
            SELECT name, position, department, major, research_field, office, degree, homepage_url, source_url
            FROM scored
            WHERE named OR id IN (SELECT id FROM nearest) OR id IN (SELECT id FROM combined)
            ORDER BY named DESC, distance""")
        .param("question", question)
        .param("embedding", Arrays.toString(embedding))
        .param("nearestLimit", nearestLimit)
        .param("combinedLimit", combinedLimit)
        .query(MatchedProfessor.class)
        .list();
  }
}
