package com.twinfang.sejongcampus.coursealias.application.service;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.coursealias.infrastructure.repository.CourseAliasRepository;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient;
import com.twinfang.sejongcampus.search.infrastructure.client.WorkerClient.CourseAliases;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import com.twinfang.sejongcampus.timetable.infrastructure.client.LectureReader;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Async;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** 별칭이 없는 과목의 별칭을 AI로 만든다. 실패해도 검색에는 영향이 없고 다음에 다시 묻는다 */
@Slf4j
@Component
@RequiredArgsConstructor
public class CourseAliasCollector {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int BATCH_SIZE = 40;
  // Claude 비용이 한 번에 몰리지 않게 한다. 과목이 2,000개여도 반나절이면 채운다
  private static final int MAX_NAMES_PER_RUN = 200;

  private final LectureReader lectureReader;
  private final CourseAliasRepository aliasRepository;
  private final CourseAliasService aliasService;
  private final WorkerClient workerClient;

  // AI를 기다리는 동안 한 스레드를 함께 쓰는 다른 예약 작업이 밀리지 않게 따로 돈다
  @Async
  @Scheduled(initialDelayString = "${app.course-alias.initial-delay:PT5M}", fixedDelayString = "PT1H")
  public void collect() {
    List<String> names = findUnprocessedNames();
    int saved = 0;
    for (int start = 0; start < names.size(); start += BATCH_SIZE) {
      try {
        List<CourseAliases> courses = workerClient.createCourseAliases(names.subList(start, Math.min(names.size(), start + BATCH_SIZE)));
        aliasService.saveGenerated(courses);
        saved += courses.size();
      } catch (CustomException e) {
        // 한 묶음이 계속 실패해도 뒤의 과목은 채운다
        log.warn("과목 별칭을 만들지 못해 다음에 다시 묻는다. {}번째 과목부터 {}개", start + 1, Math.min(BATCH_SIZE, names.size() - start));
      }
    }
    if (saved > 0) {
      log.info("과목 {}개의 별칭 저장", saved);
    }
  }

  // 1학기에만 여는 과목도 있어 지난 학기까지 본다. 많이 열리는 과목부터 묻는다
  private List<String> findUnprocessedNames() {
    LocalDate today = LocalDate.now(SEOUL);
    Term current = Term.at(today);
    Set<String> processed = aliasRepository.findCourseNames();
    Map<String, Long> counts = Stream.of(current.nextRegular(), current, Term.at(today.minusMonths(6)))
        .flatMap(term -> lectureReader.getLectures(term).stream())
        .map(Lecture::name)
        .filter(name -> !name.isEmpty() && !processed.contains(name))
        .collect(Collectors.groupingBy(Function.identity(), Collectors.counting()));
    return counts.entrySet().stream()
        .sorted(Map.Entry.<String, Long>comparingByValue().reversed().thenComparing(Map.Entry.comparingByKey()))
        .map(Map.Entry::getKey).limit(MAX_NAMES_PER_RUN).toList();
  }
}
