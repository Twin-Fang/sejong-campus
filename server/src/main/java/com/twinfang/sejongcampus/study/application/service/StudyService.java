package com.twinfang.sejongcampus.study.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.study.application.dto.request.StudyLeaveRequest;
import com.twinfang.sejongcampus.study.application.dto.request.StudyReturnRequest;
import com.twinfang.sejongcampus.study.application.dto.response.StudyGroupRankingResponse.Group;
import com.twinfang.sejongcampus.study.application.dto.response.StudyGroupRankingResponse;
import com.twinfang.sejongcampus.study.application.dto.response.StudyRankingResponse;
import com.twinfang.sejongcampus.study.application.dto.response.StudyRecordsResponse.Day;
import com.twinfang.sejongcampus.study.application.dto.response.StudyRecordsResponse;
import com.twinfang.sejongcampus.study.application.dto.response.StudySessionResponse;
import com.twinfang.sejongcampus.study.application.dto.response.StudyStatusResponse.Left;
import com.twinfang.sejongcampus.study.application.dto.response.StudyStatusResponse.Running;
import com.twinfang.sejongcampus.study.application.dto.response.StudyStatusResponse;
import com.twinfang.sejongcampus.study.core.StudyDay;
import com.twinfang.sejongcampus.study.core.StudyEndReason;
import com.twinfang.sejongcampus.study.core.StudyGroupBy;
import com.twinfang.sejongcampus.study.core.StudyPeriod;
import com.twinfang.sejongcampus.study.core.StudyRankingScope;
import com.twinfang.sejongcampus.study.infrastructure.repository.StudyRankingRepository.Participation;
import com.twinfang.sejongcampus.study.infrastructure.repository.StudyRankingRepository.Ranked;
import com.twinfang.sejongcampus.study.infrastructure.repository.StudyRankingRepository;
import com.twinfang.sejongcampus.study.infrastructure.repository.StudySessionRepository.Current;
import com.twinfang.sejongcampus.study.infrastructure.repository.StudySessionRepository.Session;
import com.twinfang.sejongcampus.study.infrastructure.repository.StudySessionRepository;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 공부 시간을 재고 순위를 낸다. 시각은 모두 DB의 시계로 재서 서버가 두 대여도 어긋나지 않는다 */
@Service
@RequiredArgsConstructor
@Transactional
public class StudyService {

  private static final int RANKING_SIZE = 100;
  // 한두 명의 시간이 학과나 학년의 순위가 되지 않게 한다
  private static final int GROUP_REQUIRED_COUNT = 3;
  private static final int MAX_YEAR = 9999;

  private final StudySessionRepository sessionRepository;
  private final StudyRankingRepository rankingRepository;

  @Transactional(readOnly = true)
  public StudyStatusResponse getStatus(UUID memberId) {
    return findStatus(memberId);
  }

  /** 이미 도는 중이면 그 기록을 그대로 준다 */
  public StudyStatusResponse start(UUID memberId) {
    sessionRepository.endOverdue(memberId);
    sessionRepository.start(memberId);
    return findStatus(memberId);
  }

  public StudyStatusResponse confirm(UUID memberId, UUID id) {
    if (!sessionRepository.confirm(id, memberId)) {
      findSession(memberId, id);
      throw new CustomException(ErrorCode.STUDY_ENDED);
    }
    return findStatus(memberId);
  }

  /** 앱을 나갔다. 10초 안에 돌아오지 않으면 나간 때에서 끝난다 */
  public StudyStatusResponse leave(UUID memberId, UUID id, StudyLeaveRequest request) {
    findSession(memberId, id);
    sessionRepository.leave(id, memberId, request.leaveNo(), request.secondsAgo());
    return findStatus(memberId);
  }

  /** 10초 안에 돌아왔다 */
  public StudyStatusResponse comeBack(UUID memberId, UUID id, StudyReturnRequest request) {
    findSession(memberId, id);
    sessionRepository.comeBack(id, memberId, request.leaveNo());
    return findStatus(memberId);
  }

  /** 이미 끝난 기록이면 그대로 준다 */
  public StudySessionResponse stop(UUID memberId, UUID id) {
    findSession(memberId, id);
    sessionRepository.end(id, StudyEndReason.STOP);
    return toResponse(findSession(memberId, id));
  }

  /** month가 null이면 이번 달이다 */
  @Transactional(readOnly = true)
  public StudyRecordsResponse getRecords(UUID memberId, YearMonth month) {
    YearMonth found = month == null ? YearMonth.from(StudyDay.at(Instant.now())) : month;
    // DB가 담지 못하는 먼 해를 받으면 조회가 실패한다
    if (found.getYear() < 1 || found.getYear() > MAX_YEAR) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    Instant from = StudyDay.startOf(found.atDay(1)), to = StudyDay.startOf(found.plusMonths(1).atDay(1));
    List<Session> sessions = sessionRepository.findBetween(memberId, from, to);
    Map<LocalDate, Duration> days = new TreeMap<>(Comparator.reverseOrder());
    sessions.forEach(it -> split(it, from, to, days));
    Duration total = days.values().stream().reduce(Duration.ZERO, Duration::plus);
    return new StudyRecordsResponse(found, total.toSeconds(),
        days.entrySet().stream().map(it -> new Day(it.getKey(), it.getValue().toSeconds())).toList(), sessions.stream().map(this::toResponse).toList());
  }

  @Transactional(readOnly = true)
  public StudyRankingResponse getRanking(UUID memberId, StudyPeriod period, StudyRankingScope scope) {
    Participation mine = rankingRepository.findParticipation(memberId);
    Instant from = startOf(period, mine);
    List<Ranked> ranking = mine.joined() ? rankingRepository.findRanking(memberId, scope, from, RANKING_SIZE) : List.of();
    return new StudyRankingResponse(mine.joined(), mine.excluded(), mine.now(), from, mine.major(), mine.grade(),
        ranking.stream().filter(it -> it.position() <= RANKING_SIZE).map(Ranked::entry).toList(),
        ranking.stream().map(Ranked::entry).filter(StudyRankingResponse.Entry::mine).findFirst().orElse(null));
  }

  @Transactional(readOnly = true)
  public StudyGroupRankingResponse getGroupRanking(UUID memberId, StudyPeriod period, StudyGroupBy by) {
    Participation me = rankingRepository.findParticipation(memberId);
    Instant from = startOf(period, me);
    List<Group> groups = me.joined() ? rankingRepository.findGroupRanking(memberId, by, from, GROUP_REQUIRED_COUNT) : List.of();
    return new StudyGroupRankingResponse(me.joined(), me.excluded(), me.now(), from, GROUP_REQUIRED_COUNT,
        groups.stream().filter(it -> it.rank() != null).toList(), me.joined() ? findMine(groups, by == StudyGroupBy.MAJOR ? me.major() : me.grade()) : null);
  }

  public void joinRanking(UUID memberId) {
    rankingRepository.join(memberId);
  }

  public void leaveRanking(UUID memberId) {
    rankingRepository.leave(memberId);
  }

  // 내 묶음에서 아무도 공부하지 않았으면 0명으로 준다
  private Group findMine(List<Group> groups, String name) {
    return groups.stream().filter(Group::mine).findFirst().orElse(name == null ? null : new Group(null, name, 0, 0, true));
  }

  private Instant startOf(StudyPeriod period, Participation participation) {
    return StudyDay.startOf(period.firstDay(StudyDay.at(participation.now())));
  }

  private StudyStatusResponse findStatus(UUID memberId) {
    Current current = sessionRepository.findCurrent(memberId);
    LocalDate today = StudyDay.at(current.now());
    Running running = current.id() == null ? null : new Running(current.id(), current.startedAt(), current.limitAt());
    return new StudyStatusResponse(current.now(), running, sessionRepository.sumSince(memberId, StudyDay.startOf(today)), today, findLeft(memberId, today));
  }

  private Left findLeft(UUID memberId, LocalDate today) {
    return sessionRepository.findLast(memberId)
        .filter(it -> it.endReason() == StudyEndReason.LEFT && !it.endedAt().isBefore(StudyDay.startOf(today)))
        .map(it -> new Left(it.endedAt(), secondsOf(it))).orElse(null);
  }

  private Session findSession(UUID memberId, UUID id) {
    return sessionRepository.find(id, memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  // from과 to 사이만 하루마다 나눠 더한다
  private void split(Session session, Instant from, Instant to, Map<LocalDate, Duration> days) {
    Instant until = session.countedUntil().isBefore(to) ? session.countedUntil() : to;
    Instant start = session.startedAt().isAfter(from) ? session.startedAt() : from;
    while (start.isBefore(until)) {
      LocalDate day = StudyDay.at(start);
      Instant next = StudyDay.startOf(day.plusDays(1));
      Instant end = next.isBefore(until) ? next : until;
      days.merge(day, Duration.between(start, end), Duration::plus);
      start = end;
    }
  }

  private StudySessionResponse toResponse(Session session) {
    return new StudySessionResponse(session.id(), session.startedAt(), session.endedAt(), session.endReason(), secondsOf(session),
        StudyDay.at(session.startedAt()));
  }

  private long secondsOf(Session session) {
    return Duration.between(session.startedAt(), session.countedUntil()).toSeconds();
  }
}
