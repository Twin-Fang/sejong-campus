package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.event.application.dto.response.EntryResponse;
import com.twinfang.sejongcampus.event.application.service.EntryGate.Saved;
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
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import org.springframework.stereotype.Component;

/**
 * 신청을 받는 곳. apply는 메모리와 Redis만 쓰고 DB를 읽거나 쓰지 않는다. 행사 정보는 EntryKeeper가 미리 올려 두고, 받은 신청도 뒤에서 모아 쓴다.
 * Redis가 비워져도 잃지 않게, DB에 쓰기 전까지는 받은 신청을 여기에도 둔다
 */
@Component
public class EntryDesk {

  private static final Duration KEEP_AFTER_CLOSE = Duration.ofDays(1);

  private final EntryEventRepository eventRepository;
  private final EntryRepository entryRepository;
  private final EntryWriter entryWriter;
  private final EntryMethods entryMethods;
  private final EntryGate gate;

  private final Map<UUID, Map<UUID, Applied>> unsaved = new ConcurrentHashMap<>();
  // 처음 읽기 전에는 null이다
  private volatile Map<UUID, EntryEvent> events;

  EntryDesk(EntryEventRepository eventRepository, EntryRepository entryRepository, EntryQueueRepository queueRepository,
      EntryWriter entryWriter, EntryMethods entryMethods) {
    this.eventRepository = eventRepository;
    this.entryRepository = entryRepository;
    this.entryWriter = entryWriter;
    this.entryMethods = entryMethods;
    this.gate = new EntryGate(queueRepository);
  }

  /** 같은 사람이 다시 누르면 같은 순번을 준다 */
  public EntryResponse apply(UUID eventId, UUID memberId) {
    gate.press(memberId);
    Instant now = Instant.now();
    EntryEvent event = requireOpen(eventId, now);
    return gate.apply(event, memberId, now, ticket -> switch (ticket.outcome()) {
      case ACCEPTED -> accept(event, memberId, ticket, now);
      case NOT_READY -> throw new CustomException(ErrorCode.ENTRY_PAUSED);
      case NOT_CHECKED -> throw new CustomException(ErrorCode.ENTRY_CHECK_REQUIRED);
      case ENROLLMENT -> throw new CustomException(ErrorCode.ENTRY_ENROLLMENT);
      case DEPARTMENT -> throw new CustomException(ErrorCode.ENTRY_DEPARTMENT);
    });
  }

  /** 신청할 때 DB를 읽지 않도록, 행사 화면을 열 때 확인한 조건을 둔다 */
  public void saveAccess(EntryEvent event, UUID memberId, Eligibility eligibility) {
    gate.saveAccess(event, memberId, eligibility);
  }

  public Optional<EntryEvent> findEvent(UUID eventId) {
    return Optional.ofNullable(events).map(it -> it.get(eventId));
  }

  /** 행사를 올리거나 고친 뒤에도 부른다 */
  public synchronized void refresh() {
    events = eventRepository.findClosingAfter(Instant.now().minus(KEEP_AFTER_CLOSE)).stream()
        .collect(Collectors.toUnmodifiableMap(EntryEvent::id, Function.identity()));
    gate.retain(events.keySet());
    unsaved.keySet().retainAll(events.keySet());
  }

  Collection<EntryEvent> getEvents() {
    return events.values();
  }

  void forgetPresses() {
    gate.forgetPresses();
  }

  /** Redis가 비워졌거나 옛 상태로 돌아갔으면 DB의 것으로 다시 채운다. 그동안은 접수를 멈춘다 */
  void prepare(EntryEvent event) throws InterruptedException {
    gate.prepare(event, () -> {
      save(event.id());
      return new Saved(entryRepository.findLastNumber(event.id()), entryRepository.findNumbers(event.id()).stream()
          .collect(Collectors.toMap(NumberRow::memberId, NumberRow::number)));
    });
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
      List<Applied> queued = gate.findPending(eventId);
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
        gate.removePending(eventId, queued);
      }
      if (queued.size() < EntryGate.BATCH_SIZE) {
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
}
