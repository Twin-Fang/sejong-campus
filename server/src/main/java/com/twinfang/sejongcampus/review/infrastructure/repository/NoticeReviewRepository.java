package com.twinfang.sejongcampus.review.infrastructure.repository;

import com.twinfang.sejongcampus.analysis.infrastructure.entity.NoticeAnalysis;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.review.core.ReviewStatus;
import com.twinfang.sejongcampus.review.infrastructure.entity.NoticeReview;
import java.time.LocalDate;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface NoticeReviewRepository extends JpaRepository<NoticeReview, UUID> {

  // 분석하지 않았거나 분석한 뒤에 제목이나 본문이 바뀌었으면 analysis는 null이다
  record ReadNotice(Notice notice, NoticeAnalysis analysis) {
  }

  Page<NoticeReview> findByStatusOrderByHandledAtDescId(ReviewStatus status, Pageable pageable);

  @Query("select r.id from NoticeReview r")
  Set<UUID> findHandledIds();

  // 고친 공지는 값이 바뀌어 빠지지 않게 모두 가져온다. 마감이 지났는지는 고치기 전 값으로 서비스에서 거른다
  @Query("""
      select new com.twinfang.sejongcampus.review.infrastructure.repository.NoticeReviewRepository$ReadNotice(n, a)
      from Notice n left join NoticeAnalysis a
        on a.noticeId = n.id and a.contentHash = hex(md5(concat(n.title, '|', n.content)))
      where (n.applyEnd >= :today or n.ruleApplyEnd >= :today or n.publishedAt >= :recentFrom or n.correctedAt is not null)
        and n.source not in :excludedSources
      order by n.publishedAt, n.id""")
  List<ReadNotice> findCandidates(LocalDate today, LocalDate recentFrom, Set<String> excludedSources);
}
