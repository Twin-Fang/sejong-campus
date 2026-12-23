package com.twinfang.sejongcampus.notice.infrastructure.repository;

import com.twinfang.sejongcampus.notice.application.dto.response.NoticeStatsResponse;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface NoticeRepository extends JpaRepository<Notice, UUID> {

  Optional<Notice> findBySourceAndArticleNo(String source, String articleNo);

  Page<Notice> findByCategory(Interest category, Pageable pageable);

  @Query("""
      select new com.twinfang.sejongcampus.notice.application.dto.response.NoticeStatsResponse(
        n.source, count(n), min(n.publishedAt), max(n.publishedAt), max(n.updatedAt))
      from Notice n group by n.source order by count(n) desc""")
  List<NoticeStatsResponse> findStats();

  @Query("select n.articleNo from Notice n where n.source = :source")
  List<String> findArticleNosBySource(String source);
}
