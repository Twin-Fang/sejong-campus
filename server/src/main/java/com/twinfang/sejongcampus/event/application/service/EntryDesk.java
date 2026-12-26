package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.event.application.dto.response.EntryResponse;
import com.twinfang.sejongcampus.event.core.Eligibility;
import com.twinfang.sejongcampus.event.core.EntryEvent;
import com.twinfang.sejongcampus.event.core.EntryState;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryEventRepository;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryQueueRepository;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryQueueRepository.Applied;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryQueueRepository.Ticket;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryRepository;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryRepository.NumberRow;
import java.time.Duration;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Semaphore;
import java.util.concurrent.TimeUnit;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Component;

/**
 * 신청을 받는 곳. apply는 메모리와 Redis만 쓰고 DB를 읽거나 쓰지 않는다. 행사 정보는 EntryKeeper가 미리 올려 두고, 받은 신청도 뒤에서 모아 쓴다.
 * Redis가 비워져도 잃지 않게, DB에 쓰기 전까지는 받은 신청을 여기에도 둔다
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class EntryDesk {

  // 신청이 몰려도 다른 기능이 쓸 자리를 남긴다. 톰캣의 스레드는 200개다
  private static final int MAX_CONCURRENT = 64;
  private static final int MAX_PRESSES = 10;
  private static final int BATCH_SIZE = 500;
  private static final Duration KEEP_AFTER_CLOSE = Duration.ofDays(1);
  // Redis가 멈췄을 때 요청마다 시간 제한만큼 기다리지 않게 잠시 받지 않는다
  private static final Duration RETRY_DELAY = Duration.ofSeconds(2);
  private static final Duration REBUILD_WAIT = Duration.ofSeconds(5);

  private final EntryEventRepository eventRepository;
  private final EntryRepository entryRepository;
  private final EntryQueueRepository queueRepository;
  private final EntryWriter entryWriter;
  private final EntryMethods entryMethods;

  private final Semaphore permits = new Semaphore(MAX_CONCURRENT);
  private final Map<UUID, Integer> presses = new ConcurrentHashMap<>();
  private final Map<UUID, Integer> knownNumbers = new ConcurrentHashMap<>();
  private final Map<UUID, Map<UUID, Applied>> unsaved = new ConcurrentHashMap<>();
  // 처음 읽기 전에는 null이다
  private volatile Map<UUID, EntryEvent> events;
  private volatile Instant pausedUntil = Instant.MIN;

  /** 같은 사람이 다시 누르면 같은 순번을 준다 */
  public EntryResponse apply(UUID eventId, UUID memberId) {
    if (presses.merge(memberId, 1, Integer::sum) > MAX_PRESSES) {
      throw new CustomException(ErrorCode.ENTRY_TOO_FAST);
    }
    Instant now = Instant.now();
    EntryEvent event = requireOpen(eventId, now);
    if (now.isBefore(pausedUntil)) {
      throw new CustomException(ErrorCode.ENTRY_PAUSED);
    }
    if (!permits.tryAcquire()) {
      throw new CustomException(ErrorCode.ENTRY_BUSY);
    }
    try {
      Ticket ticket = queueRepository.apply(event, memberId, knownNumber(event), now);
      return switch (ticket.outcome()) {
        case ACCEPTED -> accept(event, memberId, ticket, now);
        case NOT_READY -> throw new CustomException(ErrorCode.ENTRY_PAUSED);
        case NOT_CHECKED -> throw new CustomException(ErrorCode.ENTRY_CHECK_REQUIRED);
        case ENROLLMENT -> throw new CustomException(ErrorCode.ENTRY_ENROLLMENT);
        case DEPARTMENT -> throw new CustomException(ErrorCode.ENTRY_DEPARTMENT);
      };
    } catch (DataAccessException e) {
      pause(e);
      throw new CustomException(ErrorCode.ENTRY_PAUSED);
    } finally {
      permits.release();
    }
  }

  /** 신청할 때 DB를 읽지 않도록, 행사 화면을 열 때 확인한 조건을 둔다. 두지 못하면 신청할 때 화면을 다시 열게 된다 */
  public void saveAccess(EntryEvent event, UUID memberId, Eligibility eligibility) {
    if (Instant.now().isBefore(pausedUntil)) {
      return;
    }
    try {
      queueRepository.saveAccess(event, memberId, eligibility);
    } catch (DataAccessException e) {
      pause(e);
    }
  }

  public Optional<EntryEvent> findEvent(UUID eventId) {
    return Optional.ofNullable(events).map(it -> it.get(eventId));
  }

  /** 행사를 올리거나 고친 뒤에도 부른다 */
  public synchronized void refresh() {
    events = eventRepository.findClosingAfter(Instant.now().minus(KEEP_AFTER_CLOSE)).stream()
        .collect(Collectors.toUnmodifiableMap(EntryEvent::id, Function.identity()));
    knownNumbers.keySet().retainAll(events.keySet());
    unsaved.keySet().retainAll(events.keySet());
  }

  Collection<EntryEvent> getEvents() {
    return events.values();
  }

  void forgetPresses() {
    presses.clear();
  }

  /** Redis가 비워졌거나 옛 상태로 돌아갔으면 DB의 것으로 다시 채운다. 그동안은 접수를 멈춘다 */
  void prepare(EntryEvent event) throws InterruptedException {
    if (queueRepository.isReady(event.id(), knownNumber(event))) {
      return;
    }
    if (!permits.tryAcquire(MAX_CONCURRENT, REBUILD_WAIT.toMillis(), TimeUnit.MILLISECONDS)) {
      return;
    }
    try {
      save(event.id());
      int last = Math.max(entryRepository.findLastNumber(event.id()), knownNumber(event));
      queueRepository.load(event, last, entryRepository.findNumbers(event.id()).stream()
          .collect(Collectors.toMap(NumberRow::memberId, NumberRow::number)));
      log.info("행사의 접수를 준비했습니다: {} (마지막 순번 {})", event.id(), last);
    } finally {
      permits.release(MAX_CONCURRENT);
    }
  }

  /** 이 학생이 방금 한 신청이 아직 DB에 없으면 지금 쓴다 */
  void saveIfPending(UUID eventId, UUID memberId) {
    if (unsaved.getOrDefault(eventId, Map.of()).containsKey(memberId)) {
      save(eventId);
    }
  }

  /** 밀린 신청을 DB에 쓴다. Redis를 읽지 못해 다른 서버가 받은 것까지 확인하지 못했으면 거짓이다 */
  boolean save(UUID eventId) {
    while (true) {
      List<Applied> queued = findQueued(eventId);
      Collection<Applied> mine = List.copyOf(unsaved.getOrDefault(eventId, Map.of()).values());
      Map<UUID, Applied> batch = Stream.concat(mine.stream(), queued == null ? Stream.of() : queued.stream())
          .collect(Collectors.toMap(Applied::memberId, Function.identity(), (one, other) -> one));
      if (!batch.isEmpty()) {
        entryWriter.save(eventId, batch.values());
        mine.forEach(it -> unsaved.get(eventId).remove(it.memberId(), it));
      }
      if (queued == null) {
        return false;
      }
      if (!queued.isEmpty()) {
        removeQueued(eventId, queued);
      }
      if (queued.size() < BATCH_SIZE) {
        return true;
      }
    }
  }

  private EntryResponse accept(EntryEvent event, UUID memberId, Ticket ticket, Instant now) {
    int number = ticket.number();
    if (ticket.repeated()) {
      return new EntryResponse(now, number, null, null, true);
    }
    unsaved.computeIfAbsent(event.id(), id -> new ConcurrentHashMap<>()).put(memberId, new Applied(memberId, number, now));
    knownNumbers.merge(event.id(), number, Math::max);
    if (!entryMethods.get(event.method()).immediate()) {
      return new EntryResponse(now, number, EntryState.APPLIED, null, false);
    }
    return number <= event.capacity() ? new EntryResponse(now, number, EntryState.WON, null, false)
        : new EntryResponse(now, number, EntryState.WAITING, number - event.capacity(), false);
  }

  private EntryEvent requireOpen(UUID eventId, Instant now) {
    Map<UUID, EntryEvent> current = events;
    if (current == null) {
      throw new CustomException(ErrorCode.ENTRY_PAUSED);
    }
    EntryEvent event = current.get(eventId);
    if (event == null) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    if (event.canceled()) {
      throw new CustomException(ErrorCode.ENTRY_EVENT_CANCELED);
    }
    if (now.isBefore(event.opensAt())) {
      throw new CustomException(ErrorCode.ENTRY_NOT_OPEN);
    }
    if (!now.isBefore(event.closesAt())) {
      throw new CustomException(ErrorCode.ENTRY_CLOSED);
    }
    return event;
  }

  private int knownNumber(EntryEvent event) {
    return Math.max(knownNumbers.getOrDefault(event.id(), 0), event.lastNumber());
  }

  private List<Applied> findQueued(UUID eventId) {
    try {
      return queueRepository.findPending(eventId, BATCH_SIZE);
    } catch (DataAccessException e) {
      pause(e);
      return null;
    }
  }

  // 지우지 못하고 남은 것은 다음에 다시 써도 그대로다
  private void removeQueued(UUID eventId, List<Applied> queued) {
    try {
      queueRepository.removePending(eventId, queued);
    } catch (DataAccessException e) {
      pause(e);
    }
  }

  private void pause(DataAccessException e) {
    if (!Instant.now().isBefore(pausedUntil)) {
      log.warn("Redis를 쓰지 못해 행사 접수를 잠시 멈춥니다: {}", e.getMessage());
    }
    pausedUntil = Instant.now().plus(RETRY_DELAY);
  }
}
