package com.twinfang.sejongcampus.notice.infrastructure.repository;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticePost;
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
import org.springframework.data.jpa.repository.JpaSpecificationExecutor;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.NativeQuery;
import org.springframework.data.jpa.repository.Query;

public interface NoticeRepository extends JpaRepository<Notice, UUID>, JpaSpecificationExecutor<Notice> {

  Optional<Notice> findBySourceAndArticleNo(String source, String articleNo);

  List<Notice> findTop500ByIdGreaterThanOrderById(UUID after);

  Page<Notice> findByCategory(Interest category, Pageable pageable);

  List<Notice> findTop10BySourceAndSourceGoneAtIsNullOrderByPublishedAtDescCreatedAtDesc(String source);

  // 임베딩 완료 기준은 NoticeChunkRepository.findUnembedded와 같다
  @NativeQuery("""
      SELECT n.source, count(*) AS count,
        count(*) FILTER (WHERE EXISTS (
          SELECT 1 FROM notice_chunk c WHERE c.notice_id = n.id AND c.created_at >= n.updated_at)) AS embedded_count,
        min(n.published_at) AS oldest_published_at, max(n.published_at) AS latest_published_at, max(n.updated_at) AS last_saved_at
      FROM notice n GROUP BY n.source ORDER BY count DESC""")
  List<NoticeStatsResponse> findStats();

  @Query("""
      select n from Notice n
      where n.applyEnd = :today and (n.applyStart is null or n.applyStart <= :today)
        and (n.applyEndTime is null or n.applyEndTime >= :minute)
        and n.sourceGoneAt is null
        and n.source not in :excludedSources
      order by n.publishedAt desc, n.id""")
  List<Notice> findClosingOn(LocalDate today, String minute, Set<String> excludedSources);

  @Query("select n.articleNo from Notice n where n.source = :source")
  List<String> findArticleNosBySource(String source);

  @Query("""
      select new com.twinfang.sejongcampus.notice.application.dto.response.NoticePost(n.id, n.title, n.publishedAt, n.url)
      from Notice n where n.source = :source order by n.publishedAt, n.id""")
  List<NoticePost> findPostsBySource(String source);

  // 엔티티로 고치면 updated_at이 바뀌어 임베딩을 다시 만들므로 이 열만 고친다
  @Modifying
  @Query("update Notice n set n.sourceGoneAt = :goneAt where n.id in :ids and n.sourceGoneAt is null")
  void markSourceGone(List<UUID> ids, Instant goneAt);

  @Modifying
  @Query("update Notice n set n.sourceGoneAt = null where n.id in :ids and n.sourceGoneAt is not null")
  void clearSourceGone(List<UUID> ids);

  // 뒤늦게 수집된 옛날 글은 뺀다
  @Query("""
      select n from Notice n where n.createdAt >= :from and n.createdAt < :to
        and n.publishedAt >= :publishedSince and n.sourceGoneAt is null""")
  List<Notice> findArrived(Instant from, Instant to, LocalDate publishedSince);

  long countByCreatedAtGreaterThanEqual(Instant since);

  @Query("select n.publishedAt from Notice n where n.publishedAt >= :since")
  List<LocalDate> findPublishedAtSince(LocalDate since);

  @Query("select max(n.createdAt) from Notice n")
  Instant findLastCollectedAt();
}
