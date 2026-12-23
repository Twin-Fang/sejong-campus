package com.twinfang.sejongcampus.campus.infrastructure.repository;

import com.twinfang.sejongcampus.analysis.infrastructure.entity.NoticeAnalysis;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.Repository;

public interface CampusRepository extends Repository<NoticeAnalysis, UUID> {

  record AnalyzedNotice(Notice notice, NoticeAnalysis analysis) {
  }

  // 장소는 JSON 안에 있어 조건은 서비스에서 거른다
  @Query("""
      select new com.twinfang.sejongcampus.campus.infrastructure.repository.CampusRepository$AnalyzedNotice(n, a)
      from NoticeAnalysis a join Notice n on n.id = a.noticeId
      order by n.publishedAt desc, n.id""")
  List<AnalyzedNotice> findAnalyzedNotices();
}
