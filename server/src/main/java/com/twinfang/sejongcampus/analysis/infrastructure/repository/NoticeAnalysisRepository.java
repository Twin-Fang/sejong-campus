package com.twinfang.sejongcampus.analysis.infrastructure.repository;

import com.twinfang.sejongcampus.analysis.application.dto.response.AnalysisTargetResponse;
import com.twinfang.sejongcampus.analysis.infrastructure.entity.NoticeAnalysis;
import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface NoticeAnalysisRepository extends JpaRepository<NoticeAnalysis, UUID> {

  Optional<NoticeAnalysis> findByNoticeId(UUID noticeId);

  List<NoticeAnalysis> findByNoticeIdIn(Collection<UUID> noticeIds);

  // 외부 공모전은 Claude 비용이 늘어 뺀다. 분석한 뒤에 제목이나 본문이 바뀐 공지는 해시가 달라져 다시 대상이 된다
  @Query("""
      select new com.twinfang.sejongcampus.analysis.application.dto.response.AnalysisTargetResponse(
        n.id, n.title, n.content, n.publishedAt, hex(md5(concat(n.title, '|', n.content))))
      from Notice n
      where (n.applyEnd >= :today or (n.applyEnd is null and n.publishedAt >= :recentFrom))
        and n.sourceGoneAt is null
        and n.source not in :excludedSources
        and not exists (select 1 from NoticeAnalysis a
          where a.noticeId = n.id and a.contentHash = hex(md5(concat(n.title, '|', n.content))))
      order by n.publishedAt desc""")
  List<AnalysisTargetResponse> findTargets(LocalDate today, LocalDate recentFrom, Set<String> excludedSources);
}
