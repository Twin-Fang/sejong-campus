package com.twinfang.sejongcampus.adminalert.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.space.core.SpaceDay;
import com.twinfang.sejongcampus.timetable.infrastructure.repository.CurriculumRepository;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Optional;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 때마다 사람이 넣어야 하는 값 가운데 아직 없는 것을 찾는다 */
@Component
@RequiredArgsConstructor
class SetupChecker {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final List<Long> EARLY_DAYS = List.of(30L, 14L);
  private static final int DAILY_FROM = 7;
  // 수강편람은 수강신청 전에 나온다. 이보다 먼저 올린 것은 지난 학기의 것이다
  private static final int CURRICULUM_DAYS = 60;

  private final SettingService settingService;
  private final CurriculumRepository curriculumRepository;

  record Setup(String label, LocalDate due, LocalDate until) {
  }

  /** 오늘 알릴 것. 30일, 14일 전에 한 번씩, 7일 전부터는 넣을 때까지 날마다다 */
  List<String> findToRemind(LocalDate today) {
    return findMissing(today).filter(setup -> !today.isAfter(setup.until()))
        .filter(setup -> {
          long left = ChronoUnit.DAYS.between(today, setup.due());
          return left <= DAILY_FROM || EARLY_DAYS.contains(left);
        })
        .map(setup -> setup.label() + " · " + remaining(ChronoUnit.DAYS.between(today, setup.due()))).toList();
  }

  private Stream<Setup> findMissing(LocalDate today) {
    int year = today.getYear();
    LocalDate newYear = LocalDate.of(year + 1, 1, 1);
    return Stream.of(
        missing(isTermSet(SettingDefinition.TERM_FIRST_START, SettingDefinition.TERM_FIRST_END, year),
            "설정 > 학기: %d년 1학기 개강일과 종강일".formatted(year), LocalDate.of(year, 3, 1), LocalDate.of(year, 6, 30)),
        missing(isTermSet(SettingDefinition.TERM_SECOND_START, SettingDefinition.TERM_SECOND_END, year),
            "설정 > 학기: %d년 2학기 개강일과 종강일".formatted(year), LocalDate.of(year, 9, 1), LocalDate.of(year, 12, 31)),
        missing(isCurriculumUploaded(LocalDate.of(year, 2, 1)), "수강편람: %d년 1학기 파일".formatted(year), LocalDate.of(year, 2, 1), LocalDate.of(year, 3, 31)),
        missing(isCurriculumUploaded(LocalDate.of(year, 8, 1)), "수강편람: %d년 2학기 파일".formatted(year), LocalDate.of(year, 8, 1), LocalDate.of(year, 9, 30)),
        missing(SpaceDay.hasHolidays(year), "코드(SpaceDay): %d년 공휴일".formatted(year), LocalDate.of(year, 1, 1), LocalDate.of(year, 12, 31)),
        missing(SpaceDay.hasHolidays(year + 1), "코드(SpaceDay): %d년 공휴일".formatted(year + 1), newYear, newYear),
        missing(SpaceDay.isVacation(LocalDate.of(year, 7, 15)), "코드(SpaceDay): %d년 여름방학 기간".formatted(year), LocalDate.of(year, 6, 20), LocalDate.of(year, 8, 31)),
        missing(SpaceDay.isVacation(LocalDate.of(year, 12, 30)), "코드(SpaceDay): %d년 겨울방학 기간".formatted(year), LocalDate.of(year, 12, 20), LocalDate.of(year, 12, 31)))
        .flatMap(Optional::stream);
  }

  private Optional<Setup> missing(boolean ready, String label, LocalDate due, LocalDate until) {
    return ready ? Optional.empty() : Optional.of(new Setup(label, due, until));
  }

  private boolean isTermSet(SettingDefinition start, SettingDefinition end, int year) {
    Optional<LocalDate> startsOn = settingService.getDate(start), endsOn = settingService.getDate(end);
    return startsOn.isPresent() && endsOn.isPresent() && startsOn.get().getYear() == year && endsOn.get().isAfter(startsOn.get());
  }

  private boolean isCurriculumUploaded(LocalDate due) {
    return curriculumRepository.findLatestUploadedAt().map(uploadedAt -> LocalDate.ofInstant(uploadedAt, SEOUL))
        .filter(uploadedOn -> !uploadedOn.isBefore(due.minusDays(CURRICULUM_DAYS))).isPresent();
  }

  private String remaining(long left) {
    return left > 0 ? "%d일 남았어요".formatted(left) : left == 0 ? "오늘까지예요" : "%d일 지났어요".formatted(-left);
  }
}
