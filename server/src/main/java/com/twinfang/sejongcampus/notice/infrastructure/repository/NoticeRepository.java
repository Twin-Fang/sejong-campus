package com.twinfang.sejongcampus.notice.infrastructure.repository;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeStatsResponse;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.NativeQuery;
import org.springframework.data.jpa.repository.Query;

public interface NoticeRepository extends JpaRepository<Notice, UUID> {

  Optional<Notice> findBySourceAndArticleNo(String source, String articleNo);

  List<Notice> findTop500ByIdGreaterThanOrderById(UUID after);

  Page<Notice> findByCategory(Interest category, Pageable pageable);

  // 임베딩 완료 기준은 NoticeChunkRepository.findUnembedded와 같다
  @NativeQuery("""
      SELECT n.source, count(*) AS count,
        count(*) FILTER (WHERE EXISTS (
          SELECT 1 FROM notice_chunk c WHERE c.notice_id = n.id AND c.created_at >= n.updated_at)) AS embedded_count,
        min(n.published_at) AS oldest_published_at, max(n.published_at) AS latest_published_at, max(n.updated_at) AS last_saved_at
      FROM notice n GROUP BY n.source ORDER BY count DESC""")
  List<NoticeStatsResponse> findStats();

  // 신청이 시작됐고 마감 전인 공지. 외부 공모전은 학교 공지가 묻히지 않게 뺀다. 마감일을 모르는 것은 since 이후에 올라온 것만 맨 뒤에 둔다
  @Query("""
      select n from Notice n
      where (n.applyStart is null or n.applyStart <= :today)
        and (n.applyEnd >= :today or (n.applyEnd is null and n.publishedAt >= :since))
        and (n.accepting is null or n.accepting = true)
        and n.source not in :excludedSources
      order by n.applyEnd asc nulls last, n.publishedAt desc, n.id""")
  List<Notice> findOpen(LocalDate today, LocalDate since, Set<String> excludedSources);

  @Query("""
      select n from Notice n
      where n.applyEnd = :today and (n.applyStart is null or n.applyStart <= :today)
        and n.source not in :excludedSources
      order by n.publishedAt desc, n.id""")
  List<Notice> findClosingOn(LocalDate today, Set<String> excludedSources);

  @Query("select n.articleNo from Notice n where n.source = :source")
  List<String> findArticleNosBySource(String source);

  long countByCreatedAtGreaterThanEqual(Instant since);

  @Query("select n.publishedAt from Notice n where n.publishedAt >= :since")
  List<LocalDate> findPublishedAtSince(LocalDate since);

  @Query("select max(n.createdAt) from Notice n")
  Instant findLastCollectedAt();
}
