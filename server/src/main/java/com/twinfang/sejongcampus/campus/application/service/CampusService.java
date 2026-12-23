package com.twinfang.sejongcampus.campus.application.service;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult.Event;
import com.twinfang.sejongcampus.analysis.core.AnalysisResult.Place;
import com.twinfang.sejongcampus.campus.application.dto.response.CampusBuildingResponse;
import com.twinfang.sejongcampus.campus.application.dto.response.CampusEventResponse;
import com.twinfang.sejongcampus.campus.infrastructure.repository.CampusRepository;
import com.twinfang.sejongcampus.campus.infrastructure.repository.CampusRepository.AnalyzedNotice;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.Comparator;
import java.util.List;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class CampusService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final DateTimeFormatter MINUTE = DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm");
  private static final int RECENT_DAYS = 30;

  private final CampusRepository campusRepository;

  public List<CampusEventResponse> getEvents() {
    LocalDateTime now = LocalDateTime.now(SEOUL);
    return campusRepository.findAnalyzedNotices().stream()
        .filter(row -> isUpcomingOrOngoing(row.analysis().getResult().event(), now) && !buildings(row).isEmpty())
        .map(CampusService::toEvent)
        .sorted(Comparator.comparing(CampusEventResponse::start))
        .toList();
  }

  // 공지가 없는 건물은 목록에 없다
  public List<CampusBuildingResponse> getBuildings() {
    return findCurrentNotices().stream()
        .flatMap(row -> buildings(row).stream().distinct())
        .collect(Collectors.groupingBy(Function.identity(), Collectors.counting()))
        .entrySet().stream()
        .map(entry -> new CampusBuildingResponse(entry.getKey(), entry.getValue()))
        .toList();
  }

  public List<NoticeSummaryResponse> getBuildingNotices(String name) {
    return findCurrentNotices().stream()
        .filter(row -> buildings(row).contains(name))
        .map(row -> NoticeSummaryResponse.from(row.notice()))
        .toList();
  }

  private List<AnalyzedNotice> findCurrentNotices() {
    LocalDate today = LocalDate.now(SEOUL);
    return campusRepository.findAnalyzedNotices().stream()
        .filter(row -> isCurrent(row.notice(), today))
        .toList();
  }

  // 끝(없으면 시작일)이 지나지 않은 행사다. 끝나는 시각이 있으면 시각까지, 없으면 날짜로만 본다.
  // ISO 문자열은 글자 순서가 시간 순서라 바로 견준다
  private static boolean isUpcomingOrOngoing(Event event, LocalDateTime now) {
    if (event == null) {
      return false;
    }
    String end = event.end() != null ? event.end() : event.start().substring(0, 10);
    String reference = end.length() > 10 ? now.format(MINUTE) : now.toLocalDate().toString();
    return end.compareTo(reference) >= 0;
  }

  // 마감이 지나지 않았거나 최근에 올라온 공지
  private static boolean isCurrent(Notice notice, LocalDate today) {
    boolean open = notice.getApplyEnd() != null && !notice.getApplyEnd().isBefore(today);
    return open || !notice.getPublishedAt().isBefore(today.minusDays(RECENT_DAYS));
  }

  private static List<String> buildings(AnalyzedNotice row) {
    Place place = row.analysis().getResult().place();
    return place == null || place.buildings() == null ? List.of() : place.buildings();
  }

  private static CampusEventResponse toEvent(AnalyzedNotice row) {
    Event event = row.analysis().getResult().event();
    return new CampusEventResponse(NoticeSummaryResponse.from(row.notice()), buildings(row), event.start(), event.end(), event.timeKnown());
  }
}
