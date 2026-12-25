package com.twinfang.sejongcampus.campus.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.analysis.core.AnalysisResult.Event;
import com.twinfang.sejongcampus.analysis.core.AnalysisResult.Place;
import com.twinfang.sejongcampus.campus.application.dto.request.CampusEventUpdateRequest;
import com.twinfang.sejongcampus.campus.application.dto.response.AdminCampusEventResponse;
import com.twinfang.sejongcampus.campus.application.dto.response.CampusBuildingResponse;
import com.twinfang.sejongcampus.campus.application.dto.response.CampusEventResponse;
import com.twinfang.sejongcampus.campus.infrastructure.entity.CampusEventOverride;
import com.twinfang.sejongcampus.campus.infrastructure.repository.CampusEventOverrideRepository;
import com.twinfang.sejongcampus.campus.infrastructure.repository.CampusRepository;
import com.twinfang.sejongcampus.campus.infrastructure.repository.CampusRepository.AnalyzedNotice;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.cache.annotation.Cacheable;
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
  private final CampusEventOverrideRepository overrideRepository;
  private final AdminActionRepository adminActionRepository;

  @Cacheable(cacheNames = "campus-events", sync = true)
  public List<CampusEventResponse> getEvents() {
    return findCurrentEvents().stream()
        .filter(row -> !isHidden(row) && !buildings(row).isEmpty())
        .map(CampusService::toEvent)
        .sorted(Comparator.comparing(CampusEventResponse::start))
        .toList();
  }

  // 뺀 행사와 건물이 없는 행사도 다시 넣거나 건물을 정할 수 있게 함께 준다
  public List<AdminCampusEventResponse> getAdminEvents() {
    return findCurrentEvents().stream()
        .map(CampusService::toAdminEvent)
        .sorted(Comparator.comparing(AdminCampusEventResponse::start))
        .toList();
  }

  @Transactional
  @CacheEvict(cacheNames = {"campus-events", "campus-buildings", "campus-building-notices"}, allEntries = true)
  public AdminCampusEventResponse updateEvent(UUID noticeId, CampusEventUpdateRequest request, String adminName) {
    AnalyzedNotice row = findCurrentEvents().stream()
        .filter(event -> event.notice().id().equals(noticeId))
        .findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    CampusEventOverride saved = overrideRepository.save(new CampusEventOverride(
        noticeId, request.hidden(), request.buildings().stream().distinct().toList(), Instant.now(), adminName));
    adminActionRepository.insert(adminName, AdminActionType.CAMPUS_EVENT_UPDATE, row.notice().title());
    return toAdminEvent(new AnalyzedNotice(row.notice(), row.analysis(), saved));
  }

  // 공지가 없는 건물은 목록에 없다
  @Cacheable(cacheNames = "campus-buildings", sync = true)
  public List<CampusBuildingResponse> getBuildings() {
    return findCurrentNotices().stream()
        .flatMap(row -> buildings(row).stream().distinct())
        .collect(Collectors.groupingBy(Function.identity(), Collectors.counting()))
        .entrySet().stream()
        .map(entry -> new CampusBuildingResponse(entry.getKey(), entry.getValue()))
        .toList();
  }

  @Cacheable(cacheNames = "campus-building-notices", sync = true)
  public List<NoticeSummaryResponse> getBuildingNotices(String name) {
    return findCurrentNotices().stream()
        .filter(row -> buildings(row).contains(name))
        .map(AnalyzedNotice::notice)
        .toList();
  }

  private List<AnalyzedNotice> findCurrentEvents() {
    LocalDateTime now = LocalDateTime.now(SEOUL);
    return campusRepository.findAnalyzedNotices().stream()
        .filter(row -> isUpcomingOrOngoing(row.analysis().getResult().event(), now))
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
  private static boolean isCurrent(NoticeSummaryResponse notice, LocalDate today) {
    boolean open = notice.applyEnd() != null && notice.status() == NoticeSummaryResponse.Status.CURRENT;
    return open || !notice.postedAt().isBefore(today.minusDays(RECENT_DAYS));
  }

  private static boolean isHidden(AnalyzedNotice row) {
    return row.override() != null && row.override().isHidden();
  }

  // 관리자가 정한 건물이 분석 결과보다 먼저다
  private static List<String> buildings(AnalyzedNotice row) {
    if (row.override() != null) {
      return row.override().getBuildings();
    }
    Place place = row.analysis().getResult().place();
    return place == null || place.buildings() == null ? List.of() : place.buildings();
  }

  private static CampusEventResponse toEvent(AnalyzedNotice row) {
    Event event = row.analysis().getResult().event();
    return new CampusEventResponse(row.notice(), buildings(row), event.start(), event.end(), event.timeKnown());
  }

  private static AdminCampusEventResponse toAdminEvent(AnalyzedNotice row) {
    Event event = row.analysis().getResult().event();
    CampusEventOverride override = row.override();
    return new AdminCampusEventResponse(row.notice(), buildings(row), event.start(), event.end(),
        event.timeKnown(), isHidden(row), override == null ? null : override.getUpdatedAt(),
        override == null ? null : override.getUpdatedBy());
  }
}
