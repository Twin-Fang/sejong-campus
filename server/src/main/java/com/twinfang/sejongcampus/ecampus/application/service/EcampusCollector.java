package com.twinfang.sejongcampus.ecampus.application.service;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.common.infrastructure.client.SchoolGate;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Board;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.CourseHome;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Post;
import com.twinfang.sejongcampus.ecampus.core.EcampusPage.Task;
import com.twinfang.sejongcampus.ecampus.infrastructure.client.EcampusClient;
import com.twinfang.sejongcampus.ecampus.infrastructure.repository.EcampusCollectRepository;
import com.twinfang.sejongcampus.timetable.application.service.ClassTimeService;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicBoolean;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataAccessException;
import org.springframework.scheduling.annotation.Async;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * 연결한 회원의 집현캠퍼스를 차례로 본다. 과목의 글은 듣는 회원 가운데 한 명의 접속으로 한 번만 보고,
 * 나머지 회원은 과목 목록과 끝나지 않은 할 일의 상태만 본다
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class EcampusCollector {

  private static final String ZONE = "Asia/Seoul";
  private static final ZoneId SEOUL = ZoneId.of(ZONE);
  // 30분마다 부르므로, 방금 본 회원만 빼고 다시 본다. 방학에는 하루에 한 번이다
  private static final Duration TERM_INTERVAL = Duration.ofMinutes(20);
  private static final Duration VACATION_INTERVAL = Duration.ofHours(23);
  private static final Duration FRESH = Duration.ofMinutes(10);
  private static final int MAX_FAILURES = 3;

  private final SchoolGate schoolGate;
  private final EcampusClient ecampusClient;
  private final EcampusCollectRepository repository;
  private final EcampusNotifier ecampusNotifier;
  private final ClassTimeService classTimeService;
  private final AtomicBoolean running = new AtomicBoolean();
  private final Set<UUID> collecting = ConcurrentHashMap.newKeySet();

  // 학교를 기다리는 동안 다른 예약 작업이 밀리지 않게 따로 돌린다
  @Async
  @Scheduled(cron = "${app.ecampus.collect-cron:0 5/30 7-23 * * *}", zone = ZONE)
  public void collectAll() {
    if (!running.compareAndSet(false, true)) {
      return;
    }
    try {
      boolean inTerm = classTimeService.isInTerm(LocalDate.now(SEOUL));
      List<UUID> dueMembers = repository.findDueMembers(Instant.now().minus(inTerm ? TERM_INTERVAL : VACATION_INTERVAL));
      schoolGate.inBackground(() -> collect(dueMembers));
      ecampusNotifier.sendNewPosts();
      repository.deleteUnusedCourses();
    } finally {
      running.set(false);
    }
  }

  /** 이 회원의 과목을 모으고 있는지 */
  public boolean isCollecting(UUID memberId) {
    return collecting.contains(memberId);
  }

  /** collect를 부르기 전에 표시한다. 이미 모으고 있으면 false */
  public boolean begin(UUID memberId) {
    return collecting.add(memberId);
  }

  @Async
  public void collectMember(UUID memberId) {
    try {
      collect(List.of(memberId));
      ecampusNotifier.sendNewPosts();
    } finally {
      collecting.remove(memberId);
    }
  }

  /** 과목 목록을 집현캠퍼스와 맞춘다. 접속할 수 없으면 예외를 던진다 */
  public void collectCourses(UUID memberId) {
    try {
      repository.saveCourses(memberId, ecampusClient.getCourses(memberId), Term.at(LocalDate.now(SEOUL)));
    } catch (CustomException e) {
      if (e.getErrorCode() == ErrorCode.SCHOOL_LOGIN_REQUIRED && repository.requirePassword(memberId)) {
        ecampusNotifier.sendReconnect(memberId);
      }
      throw e;
    }
  }

  private void collect(List<UUID> memberIds) {
    List<UUID> reached = new ArrayList<>();
    int failures = 0;
    for (UUID memberId : memberIds) {
      try {
        collectCourses(memberId);
        reached.add(memberId);
        failures = 0;
      } catch (CustomException | DataAccessException e) {
        // 모으는 사이에 연결을 끊은 회원은 저장할 곳이 없어 DB 오류가 난다
        if (isUnavailable(e) && ++failures >= MAX_FAILURES) {
          log.warn("집현캠퍼스가 연속으로 답하지 않아 다음에 다시 모읍니다");
          return;
        }
      }
    }
    for (Map.Entry<Long, List<UUID>> course : repository.findMembersByCourse(reached).entrySet()) {
      failures = collectCourse(course.getKey(), course.getValue()) ? 0 : failures + 1;
      if (failures >= MAX_FAILURES) {
        log.warn("집현캠퍼스 과목을 연속으로 읽지 못해 다음에 다시 모읍니다");
        return;
      }
    }
    reached.forEach(repository::markChecked);
    if (!reached.isEmpty()) {
      log.info("집현캠퍼스를 모았습니다: 회원 {}명 가운데 {}명", memberIds.size(), reached.size());
    }
  }

  // 한 회원의 접속으로 안 되면 다음 회원으로 본다
  private boolean collectCourse(long courseId, List<UUID> memberIds) {
    boolean collected = repository.isCollectedAfter(courseId, Instant.now().minus(FRESH));
    int failures = 0;
    for (UUID memberId : memberIds) {
      try {
        if (!collected) {
          CourseHome home = ecampusClient.getCourseHome(memberId, courseId);
          Map<Board, List<Post>> posts = new LinkedHashMap<>();
          home.boards().forEach(board -> posts.put(board, ecampusClient.getPosts(memberId, board.id())));
          List<Task> tasks = getTasks(memberId, courseId, home);
          repository.savePosts(courseId, posts, home.materials(), LocalDate.now(SEOUL));
          repository.saveTasks(memberId, courseId, tasks);
          collected = true;
        } else if (repository.needsState(memberId, courseId, Instant.now())) {
          collectTasks(memberId, courseId);
        }
        failures = 0;
      } catch (CustomException | DataAccessException e) {
        if (++failures >= MAX_FAILURES) {
          return false;
        }
      }
    }
    return collected;
  }

  /** 이 회원의 과제와 영상만 다시 본다 */
  void collectTasks(UUID memberId, long courseId) {
    repository.saveTasks(memberId, courseId, getTasks(memberId, courseId, ecampusClient.getCourseHome(memberId, courseId)));
  }

  private List<Task> getTasks(UUID memberId, long courseId, CourseHome home) {
    List<Task> tasks = new ArrayList<>(home.videos());
    if (home.hasAssignments()) {
      tasks.addAll(ecampusClient.getAssignments(memberId, courseId));
    }
    return tasks;
  }

  private static boolean isUnavailable(RuntimeException e) {
    return e instanceof CustomException known && (known.getErrorCode() == ErrorCode.ECAMPUS_UNAVAILABLE || SchoolGate.isHeld(known));
  }
}
