package com.twinfang.sejongcampus.notice.infrastructure.repository;

import com.twinfang.sejongcampus.notice.application.dto.response.NoticeStatsResponse;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.time.LocalDate;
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

  // 신청이 시작됐고 마감 전인 공지. 마감일을 모르는 것은 since 이후에 올라온 것만 맨 뒤에 둔다
  @Query("""
      select n from Notice n
      where (n.applyStart is null or n.applyStart <= :today)
        and (n.applyEnd >= :today or (n.applyEnd is null and n.publishedAt >= :since))
      order by n.applyEnd asc nulls last, n.publishedAt desc, n.id""")
  List<Notice> findOpen(LocalDate today, LocalDate since);

  @Query("""
      select n from Notice n
      where n.applyEnd = :today and (n.applyStart is null or n.applyStart <= :today)
      order by n.publishedAt desc, n.id""")
  List<Notice> findClosingOn(LocalDate today);

  @Query("select n.articleNo from Notice n where n.source = :source")
  List<String> findArticleNosBySource(String source);
}
