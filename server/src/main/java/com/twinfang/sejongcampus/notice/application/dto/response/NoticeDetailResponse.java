package com.twinfang.sejongcampus.notice.application.dto.response;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.entity.NoticeAttachment;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Objects;
import java.util.UUID;

// analyzed가 false면 지원 조건 이하의 값은 "없음"이 아니라 아직 모르는 것이다
public record NoticeDetailResponse(UUID id, String title, Interest category, String source, String organization, LocalDate postedAt,
    LocalDate applyStart, LocalDate applyEnd, NoticeSummaryResponse.Status status, String url, String content,
    List<NoticeAttachment> attachments, boolean analyzed, ApplyState applyState, String applyEndTime, Event event, Place place,
    List<AnalysisResult.Program> eligibility, List<String> submissions) {

  public enum ApplyState { OPEN, NOT_YET, CLOSED }

  public record Event(String start, String end, boolean timeKnown) {
  }

  public record Place(String text, List<String> buildings) {
  }

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  public static NoticeDetailResponse of(Notice notice, AnalysisResult analysis) {
    NoticeSummaryResponse summary = NoticeSummaryResponse.from(notice);
    boolean analyzed = analysis != null;
    return new NoticeDetailResponse(summary.id(), summary.title(), summary.category(), summary.source(), summary.organization(),
        summary.postedAt(), summary.applyStart(), summary.applyEnd(), summary.status(), summary.url(), notice.getContent(),
        notice.getAttachments(), analyzed, applyState(notice), analyzed ? applyEndTime(notice, analysis.applyEnd()) : null,
        analyzed ? event(analysis.event()) : null, analyzed ? place(analysis.place()) : null,
        analyzed ? analysis.programs() : List.of(), analyzed ? analysis.submissions() : List.of());
  }

  private static ApplyState applyState(Notice notice) {
    LocalDate today = LocalDate.now(SEOUL);
    if (notice.getApplyEnd() != null && notice.getApplyEnd().isBefore(today)) {
      return ApplyState.CLOSED;
    }
    return notice.getApplyStart() != null && notice.getApplyStart().isAfter(today) ? ApplyState.NOT_YET : ApplyState.OPEN;
  }

  // 분석이 읽은 마감일이 저장된 마감일과 다르면 그 시각을 믿을 수 없다
  private static String applyEndTime(Notice notice, AnalysisResult.ApplyDate end) {
    return end != null && Objects.equals(end.date(), Objects.toString(notice.getApplyEnd(), null)) ? end.time() : null;
  }

  private static Event event(AnalysisResult.Event event) {
    return event == null ? null : new Event(event.start(), event.end(), event.timeKnown());
  }

  private static Place place(AnalysisResult.Place place) {
    return place == null ? null : new Place(place.text(), place.buildings());
  }
}
