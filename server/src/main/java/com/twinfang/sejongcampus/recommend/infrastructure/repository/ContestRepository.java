package com.twinfang.sejongcampus.recommend.infrastructure.repository;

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
public class ContestRepository {

  private final JdbcClient jdbcClient;

  // field는 공모 분야다. 사이트가 알려 주지 않으면 null이다
  public record MatchedContest(UUID noticeId, String field) {
  }

  // 신청 중이고 대학생이 참가할 수 있는 외부 공모전을 학생과 뜻이 가까운 순서로 찾는다.
  // 공모 분야와 참가 대상은 worker/app/contests.py가 본문 맨 앞에 적으므로 첫 조각만 본다
  public List<MatchedContest> findNearest(float[] student, LocalDate today, int limit) {
    return jdbcClient.sql("""
            SELECT n.id AS notice_id, substring(c.content from '공모 분야: ([^\\n]+)') AS field
            FROM notice n JOIN notice_chunk c ON c.notice_id = n.id AND c.chunk_index = 0
            WHERE n.source IN (:sources)
              AND (n.apply_start IS NULL OR n.apply_start <= :today)
              AND (n.apply_end IS NULL OR n.apply_end >= :today)
              AND coalesce(substring(c.content from '참가 대상: ([^\\n]+)'), '대학생') ~ '대학생|제한 없음'
            ORDER BY c.embedding <=> CAST(:student AS vector) LIMIT :limit""")
        .param("sources", ExternalSources.NAMES)
        .param("today", today)
        .param("student", Arrays.toString(student))
        .param("limit", limit)
        .query(MatchedContest.class)
        .list();
  }
}
