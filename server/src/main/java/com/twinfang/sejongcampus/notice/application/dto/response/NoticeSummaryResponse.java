package com.twinfang.sejongcampus.notice.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.core.ApplyPeriod;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

public record NoticeSummaryResponse(UUID id, String title, Interest category, String source, String organization, LocalDate postedAt,
    LocalDate applyStart, LocalDate applyEnd, String applyEndTime, Status status, String url) {

  public enum Status { CURRENT, EXPIRED, GONE }

  // 학과 게시판은 작성자 이름을 "경**"처럼 가려 적는다. 부서가 아니므로 게시판 이름을 보인다
  // 본문을 빼고 필요한 열만 읽는 조회(CampusRepository)에서도 쓴다
  public NoticeSummaryResponse(UUID id, String title, Interest category, String source, String department, LocalDate publishedAt,
      LocalDate applyStart, LocalDate applyEnd, String applyEndTime, Instant sourceGoneAt, String url) {
    this(id, title, category, source, department.isBlank() || department.contains("*") ? source : department, publishedAt, applyStart, applyEnd,
        applyEndTime, status(applyEnd, applyEndTime, sourceGoneAt), url);
  }

  public static NoticeSummaryResponse from(Notice notice) {
    return new NoticeSummaryResponse(notice.getId(), notice.getTitle(), notice.getCategory(), notice.getSource(),
        notice.getDepartment(), notice.getPublishedAt(), notice.getApplyStart(), notice.getApplyEnd(), notice.getApplyEndTime(),
        notice.getSourceGoneAt(), notice.getUrl());
  }

  // 마감이 지났어도 원문을 열 수 없다는 것을 먼저 알린다
  private static Status status(LocalDate applyEnd, String applyEndTime, Instant sourceGoneAt) {
    if (sourceGoneAt != null) {
      return Status.GONE;
    }
    return ApplyPeriod.isClosed(applyEnd, applyEndTime) ? Status.EXPIRED : Status.CURRENT;
  }
}
