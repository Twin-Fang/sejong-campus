package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.club.application.service.ClubCsv;
import com.twinfang.sejongcampus.club.application.service.ClubTimes;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.event.application.dto.request.EventCheckInRequest;
import com.twinfang.sejongcampus.event.application.dto.request.EventRequest;
import com.twinfang.sejongcampus.event.application.dto.response.EventCheckInResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventHostResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventMethodResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventOptionsResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventPassResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventPersonResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventStatusResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventSummaryResponse;
import com.twinfang.sejongcampus.event.core.EntryEvent;
import com.twinfang.sejongcampus.event.core.EntryState;
import com.twinfang.sejongcampus.event.core.EntryStatus;
import com.twinfang.sejongcampus.event.core.EventHostType;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryEventRepository;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryEventRepository.EventValues;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryRepository;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryRepository.Counts;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryRepository.PersonRow;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryRepository.WonRow;
import com.twinfang.sejongcampus.official.application.service.OfficialAccess;
import java.time.Instant;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.Arrays;
import java.util.List;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/** 운영진이 행사를 올리고, 현황을 보고, 다음 순번에게 넘기고, 현장에서 확인한다. 바꾼 뒤에는 접수가 쓰는 메모리도 새로 읽는다 */
@Service
@RequiredArgsConstructor
public class EventHostService {

  private static final DateTimeFormatter RECEIVED_AT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm").withZone(ClubTimes.SEOUL);

  private final EntryDesk entryDesk;
  private final EntryEventRepository eventRepository;
  private final EntryRepository entryRepository;
  private final EntryMethods entryMethods;
  private final EntryNotices entryNotices;
  private final EntryTickets entryTickets;
  private final EventHosts eventHosts;
  private final OfficialAccess officialAccess;
  private final TransactionTemplate transactionTemplate;

  public EventOptionsResponse getOptions(UUID memberId) {
    return new EventOptionsResponse(eventHosts.findManaged(memberId).stream().filter(it -> officialAccess.isOpen(it.id())).toList(),
        entryMethods.all().stream().map(it -> new EventMethodResponse(it.code(), it.label(), it.immediate())).toList());
  }

  public Page<EventSummaryResponse> getHosted(UUID managerId, int page, int size) {
    List<EventHostResponse> hosts = eventHosts.findManaged(managerId);
    return eventRepository.findHosted(idsOf(hosts, EventHostType.CLUB), idsOf(hosts, EventHostType.GROUP), PageRequest.of(page, size))
        .map(this::toSummary);
  }

  /** 멈추거나 지운 단체는 새 행사를 열 수 없다. 이미 연 행사는 끝까지 맡는다 */
  public UUID create(UUID managerId, EventRequest request) {
    eventHosts.requireManager(request.hostType(), request.hostId(), managerId);
    officialAccess.requireOpen(request.hostId());
    Stream.of(request.opensAt(), request.closesAt(), request.receiveStartsAt(), request.receiveEndsAt())
        .forEach(time -> ClubTimes.requireUpcoming(time, null));
    requireDecidedBeforeReceive(request);
    UUID id = eventRepository.create(request.hostType(), request.hostId(), toValues(request, null));
    entryDesk.refresh();
    return id;
  }

  /** 신청이 열린 뒤에는 방식과 여는 시각을 바꾸지 못하고 수량은 늘리기만 한다. 늘린 만큼 다음 순번이 바로 당첨된다 */
  public void update(UUID eventId, UUID managerId, EventRequest request) {
    transactionTemplate.executeWithoutResult(status -> {
      EntryEvent event = lockManaged(eventId, managerId);
      requireOngoing(event);
      requireChangeable(event, request);
      eventRepository.update(eventId, toValues(request, event));
      if (request.capacity() > event.capacity()) {
        entryRepository.excludeSuspended(eventId);
        entryNotices.notifyPromoted(event, entryRepository.promoteWithin(eventId, request.capacity()));
      }
    });
    entryDesk.refresh();
  }

  public void cancel(UUID eventId, UUID managerId) {
    requireManaged(eventId, managerId);
    cancel(eventId);
  }

  /** 권한은 부르는 쪽이 확인한다. 신청했거나 여는 알림을 기다리던 학생에게 알리고 행사의 이름을 준다 */
  String cancel(UUID eventId) {
    entryDesk.save(eventId);
    String name = transactionTemplate.execute(status -> {
      EntryEvent event = eventRepository.lock(eventId).orElseThrow(this::notFound);
      requireOngoing(event);
      eventRepository.cancel(eventId);
      List<UUID> waiting = event.opened() ? List.of() : eventRepository.findAlarmReceivers(eventId);
      entryNotices.notifyCanceled(event, Stream.concat(entryRepository.findParticipants(eventId).stream(), waiting.stream()).distinct().toList());
      return event.name();
    });
    entryDesk.refresh();
    return name;
  }

  public EventStatusResponse getStatus(UUID eventId, UUID managerId) {
    return getStatus(requireManaged(eventId, managerId));
  }

  EventStatusResponse getStatus(EntryEvent event) {
    Counts counts = entryRepository.count(event.id());
    int late = findLate(event).size();
    int open = Math.max(0, event.capacity() - counts.seated());
    return new EventStatusResponse(Instant.now(), toSummary(event), counts.applied(), counts.received(), counts.seated() - counts.received(),
        counts.waiting(), late, open, Math.min(counts.waiting(), late + open));
  }

  public Page<EventPersonResponse> getPeople(UUID eventId, UUID managerId, String query, int page, int size) {
    requireManaged(eventId, managerId);
    return entryRepository.findPeople(eventId, query, PageRequest.of(page, size)).map(EventPersonResponse::from);
  }

  public ClubCsv download(UUID eventId, UUID managerId) {
    EntryEvent event = requireManaged(eventId, managerId);
    List<List<String>> rows = entryRepository.findPeople(eventId, "", PageRequest.of(0, Integer.MAX_VALUE)).stream()
        .map(EventPersonResponse::from)
        .map(it -> Arrays.asList(String.valueOf(it.number()), it.name(), it.department(), it.admissionYear(), labelOf(it.state()),
            it.receivedAt() == null ? "" : RECEIVED_AT.format(it.receivedAt())))
        .toList();
    return ClubCsv.of("%s_신청_%s.csv".formatted(event.name(), LocalDate.now(ClubTimes.SEOUL)),
        List.of("순번", "이름", "학과", "입학 연도", "상태", "받은 때"), rows);
  }

  /** 늦은 사람의 자리와 취소해서 빈 자리를 다음 순번에게 넘긴다. 기다리는 사람이 없으면 늦은 사람도 그대로 둔다 */
  public EventPassResponse pass(UUID eventId, UUID managerId) {
    EntryEvent found = requireManaged(eventId, managerId);
    // 앞 번호가 아직 저장되지 않았으면 그 자리를 빈 것으로 잘못 센다
    if (!entryDesk.save(eventId) && !found.closed()) {
      throw new CustomException(ErrorCode.ENTRY_PAUSED);
    }
    return transactionTemplate.execute(status -> {
      EntryEvent event = lockManaged(eventId, managerId);
      requireOngoing(event);
      entryRepository.excludeSuspended(eventId);
      if (entryRepository.count(eventId).waiting() == 0) {
        throw new CustomException(ErrorCode.ENTRY_NO_WAITING);
      }
      int missed = entryRepository.markMissed(findLate(event));
      int open = event.capacity() - entryRepository.count(eventId).seated();
      if (open <= 0) {
        throw new CustomException(ErrorCode.ENTRY_NO_SEAT);
      }
      List<UUID> promoted = entryRepository.promoteNext(eventId, open);
      entryNotices.notifyPromoted(event, promoted);
      return new EventPassResponse(missed, promoted.size());
    });
  }

  /** 늦었어도 아직 다음 순번에게 넘기지 않았으면 받을 수 있다 */
  public EventCheckInResponse checkIn(UUID eventId, UUID managerId, EventCheckInRequest request) {
    EntryEvent event = requireManaged(eventId, managerId);
    if (event.canceled()) {
      throw new CustomException(ErrorCode.ENTRY_EVENT_CANCELED);
    }
    boolean scanned = request.code() != null;
    UUID entryId = scanned ? entryTickets.read(request.code()) : request.entryId();
    PersonRow person = entryRepository.findPerson(entryId)
        .orElseThrow(() -> new CustomException(scanned ? ErrorCode.ENTRY_TICKET_WRONG : ErrorCode.RESOURCE_NOT_FOUND));
    if (!person.eventId().equals(eventId)) {
      throw new CustomException(scanned ? ErrorCode.ENTRY_TICKET_OTHER_EVENT : ErrorCode.RESOURCE_NOT_FOUND);
    }
    boolean received = entryRepository.receive(entryId);
    PersonRow latest = entryRepository.findPerson(entryId).orElseThrow(this::notFound);
    if (latest.status() != EntryStatus.RECEIVED) {
      throw new CustomException(ErrorCode.ENTRY_NOT_RECEIVABLE);
    }
    return new EventCheckInResponse(!received, EventPersonResponse.from(latest), entryRepository.count(eventId).received(), event.capacity());
  }

  private List<UUID> findLate(EntryEvent event) {
    Instant now = Instant.now();
    return entryRepository.findWon(event.id()).stream().filter(it -> isLate(event, it, now)).map(WonRow::id).toList();
  }

  private boolean isLate(EntryEvent event, WonRow won, Instant now) {
    Instant receiveBy = event.receiveBy(won.promotedAt());
    return receiveBy != null && now.isAfter(receiveBy);
  }

  private void requireChangeable(EntryEvent event, EventRequest request) {
    if (event.opened() && (!event.method().equals(request.method()) || !ClubTimes.isSame(event.opensAt(), request.opensAt())
        || request.capacity() < event.capacity())) {
      throw new CustomException(ErrorCode.ENTRY_EVENT_OPENED);
    }
    if (event.closed() && !ClubTimes.isSame(event.closesAt(), request.closesAt())) {
      throw new CustomException(ErrorCode.ENTRY_EVENT_CLOSED);
    }
    ClubTimes.requireUpcoming(request.opensAt(), event.opensAt());
    ClubTimes.requireUpcoming(request.closesAt(), event.closesAt());
    ClubTimes.requireUpcoming(request.receiveStartsAt(), event.receiveStartsAt());
    ClubTimes.requireUpcoming(request.receiveEndsAt(), event.receiveEndsAt());
    requireDecidedBeforeReceive(request);
  }

  private void requireDecidedBeforeReceive(EventRequest request) {
    if (!entryMethods.get(request.method()).immediate() && request.closesAt().isAfter(request.receiveStartsAt())) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "마감한 뒤에 뽑으니 받기 시작하기 전에 신청을 마감해 주세요.");
    }
  }

  // 화면을 거치면 1초보다 작은 값이 잘리므로 그대로 둔 시각은 저장된 값을 쓴다
  private EventValues toValues(EventRequest request, EntryEvent saved) {
    return new EventValues(request.name().strip(), request.description(), request.place().strip(),
        keep(request.receiveStartsAt(), saved == null ? null : saved.receiveStartsAt()),
        keep(request.receiveEndsAt(), saved == null ? null : saved.receiveEndsAt()), request.capacity(), request.method(),
        keep(request.opensAt(), saved == null ? null : saved.opensAt()), keep(request.closesAt(), saved == null ? null : saved.closesAt()),
        request.lateMinutes(), request.leaveAllowed(), request.departments());
  }

  private Instant keep(Instant time, Instant saved) {
    return ClubTimes.isSame(time, saved) ? saved : time;
  }

  private void requireOngoing(EntryEvent event) {
    if (event.canceled()) {
      throw new CustomException(ErrorCode.ENTRY_EVENT_CANCELED);
    }
    if (event.ended()) {
      throw new CustomException(ErrorCode.ENTRY_EVENT_ENDED);
    }
  }

  private EntryEvent requireManaged(UUID eventId, UUID managerId) {
    return requireManager(eventRepository.find(eventId).orElseThrow(this::notFound), managerId);
  }

  private EntryEvent lockManaged(UUID eventId, UUID managerId) {
    return requireManager(eventRepository.lock(eventId).orElseThrow(this::notFound), managerId);
  }

  private EntryEvent requireManager(EntryEvent event, UUID managerId) {
    eventHosts.requireManager(event.hostType(), event.hostId(), managerId);
    return event;
  }

  private EventSummaryResponse toSummary(EntryEvent event) {
    return EventSummaryResponse.of(event, entryMethods.get(event.method()), null);
  }

  private List<UUID> idsOf(List<EventHostResponse> hosts, EventHostType type) {
    return hosts.stream().filter(it -> it.type() == type).map(EventHostResponse::id).toList();
  }

  private String labelOf(EntryState state) {
    return switch (state) {
      case APPLIED -> "신청";
      case WAITING -> "다음 순번";
      case WON -> "아직 안 옴";
      case RECEIVED -> "받음";
      case CANCELED -> "취소";
      case MISSED -> "늦어서 넘김";
      case EXCLUDED -> "제외";
    };
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
