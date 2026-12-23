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
import org.springframework.data.jpa.repository.NativeQuery;
import org.springframework.data.jpa.repository.Query;

public interface NoticeRepository extends JpaRepository<Notice, UUID> {

  Optional<Notice> findBySourceAndArticleNo(String source, String articleNo);

  Page<Notice> findByCategory(Interest category, Pageable pageable);

  // 임베딩 완료 기준은 NoticeChunkRepository.findUnembedded와 같다
  @NativeQuery("""
      SELECT n.source, count(*) AS count,
        count(*) FILTER (WHERE EXISTS (
          SELECT 1 FROM notice_chunk c WHERE c.notice_id = n.id AND c.created_at >= n.updated_at)) AS embedded_count,
        min(n.published_at) AS oldest_published_at, max(n.published_at) AS latest_published_at, max(n.updated_at) AS last_saved_at
      FROM notice n GROUP BY n.source ORDER BY count DESC""")
  List<NoticeStatsResponse> findStats();

  @Query("select n.articleNo from Notice n where n.source = :source")
  List<String> findArticleNosBySource(String source);
}
