package com.twinfang.sejongcampus.recommend.infrastructure.repository;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.core.ExternalSources;
import java.time.LocalDate;
import java.util.Arrays;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// vector 타입은 JPA 기본 매핑이 없어 SQL로 직접 다룬다
@Repository
@RequiredArgsConstructor
public class ExternalPostingRepository {

  private final JdbcClient jdbcClient;

  // summary는 본문의 첫 조각이다. 분야와 참가 대상이 맨 앞에 있다
  public record Posting(UUID noticeId, String title, String organization, String summary) {
  }

  // 신청 중이고 대학생이 참가할 수 있는 외부 공모전이나 대외활동을 학생과 뜻이 가까운 순서로 찾는다.
  // 참가 대상은 worker/app/contests.py가 본문 맨 앞에 적으므로 첫 조각만 본다. 제목이 같은 글은 하나만 남긴다
  public List<Posting> findNearest(Interest category, float[] student, LocalDate today, int limit) {
    return jdbcClient.sql("""
            SELECT notice_id, title, organization, summary FROM (
              SELECT DISTINCT ON (regexp_replace(n.title, '\\s', '', 'g')) n.id AS notice_id, n.title,
                n.department AS organization, c.content AS summary, c.embedding <=> CAST(:student AS vector) AS distance
              FROM notice n JOIN notice_chunk c ON c.notice_id = n.id AND c.chunk_index = 0
              WHERE n.source IN (:sources) AND n.category = :category
                AND (n.apply_start IS NULL OR n.apply_start <= :today)
                AND (n.apply_end IS NULL OR n.apply_end >= :today)
                AND coalesce(substring(c.content from '참가 대상: ([^\\n]+)'), '대학생') ~ '대학생|제한 없음'
              ORDER BY regexp_replace(n.title, '\\s', '', 'g'), distance
            ) posting
            ORDER BY distance LIMIT :limit""")
        .param("sources", ExternalSources.NAMES)
        .param("category", category.name())
        .param("today", today)
        .param("student", Arrays.toString(student))
        .param("limit", limit)
        .query(Posting.class)
        .list();
  }
}
