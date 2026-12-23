package com.twinfang.sejongcampus.campus.infrastructure.repository;

import com.twinfang.sejongcampus.analysis.infrastructure.entity.NoticeAnalysis;
import com.twinfang.sejongcampus.campus.infrastructure.entity.CampusEventOverride;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.Repository;

public interface CampusRepository extends Repository<NoticeAnalysis, UUID> {

  // 관리자가 고친 적이 없으면 override는 null이다
  record AnalyzedNotice(NoticeSummaryResponse notice, NoticeAnalysis analysis, CampusEventOverride override) {
  }

  // 공지 본문은 커서 읽지 않는다. 장소는 JSON 안에 있어 조건은 서비스에서 거른다
  @Query("""
      select new com.twinfang.sejongcampus.campus.infrastructure.repository.CampusRepository$AnalyzedNotice(
        new com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse(
          n.id, n.title, n.category, n.source, n.department, n.publishedAt, n.applyStart, n.applyEnd, n.applyEndTime, n.sourceGoneAt, n.url), a, o)
      from NoticeAnalysis a join Notice n on n.id = a.noticeId
        left join CampusEventOverride o on o.noticeId = a.noticeId
      where n.sourceGoneAt is null
      order by n.publishedAt desc, n.id""")
  List<AnalyzedNotice> findAnalyzedNotices();
}
