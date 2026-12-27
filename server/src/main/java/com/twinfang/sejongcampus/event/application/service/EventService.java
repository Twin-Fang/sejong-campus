package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.event.application.dto.response.EventResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventSummaryResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventTicketResponse;
import com.twinfang.sejongcampus.event.application.dto.response.EventsResponse;
import com.twinfang.sejongcampus.event.application.dto.response.MyEntryResponse;
import com.twinfang.sejongcampus.event.core.Eligibility;
import com.twinfang.sejongcampus.event.core.EntryEvent;
import com.twinfang.sejongcampus.event.core.EntryStatus;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryEventRepository;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryRepository;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryRepository.MyEntry;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;

/** 학생이 보는 행사와 내 신청. 신청하기는 EntryDesk가 받는다 */
@Service
@RequiredArgsConstructor
public class EventService {

  private static final Duration TICKET_LIFETIME = Duration.ofSeconds(30);

  private final EntryDesk entryDesk;
  private final EntryWriter entryWriter;
  private final EntryEventRepository eventRepository;
  private final EntryRepository entryRepository;
  private final EntryMethods entryMethods;
  private final EntryTickets entryTickets;
  private final MemberService memberService;

  public EventsResponse getEvents(UUID memberId) {
    List<EntryEvent> open = eventRepository.findOpen();
    List<EntryEvent> mine = eventRepository.findMine(memberId);
    List<UUID> mineIds = mine.stream().map(EntryEvent::id).toList();
    return new EventsResponse(Instant.now(), toSummaries(open.stream().filter(it -> !mineIds.contains(it.id())).toList(), memberId),
        toSummaries(mine, memberId));
  }

  /** 한 단체가 열고 있는 행사 */
  public List<EventSummaryResponse> getOpen(UUID hostId, UUID memberId) {
    return toSummaries(eventRepository.findOpen().stream().filter(it -> it.hostId().equals(hostId)).toList(), memberId);
  }

  public Page<EventSummaryResponse> getPast(UUID memberId, int page, int size) {
    Page<EntryEvent> past = eventRepository.findPast(PageRequest.of(page, size));
    Map<UUID, MyEntry> entries = findEntries(past.getContent(), memberId);
    return past.map(event -> toSummary(event, entries.get(event.id())));
  }

  /** 신청할 때 DB를 읽지 않도록 조건에 맞는지 여기서 확인해 둔다 */
  public EventResponse getEvent(UUID eventId, UUID memberId) {
    EntryEvent event = findEvent(eventId);
    Member member = memberService.getMember(memberId);
    Eligibility eligibility = Eligibility.of(member.getEnrollmentStatus(), member.getMajor(), event.leaveAllowed(), event.departments());
    if (!event.closed() && !event.canceled()) {
      entryDesk.saveAccess(event, memberId, eligibility);
    }
    entryDesk.saveIfPending(eventId, memberId);
    MyEntryResponse entry = MyEntryResponse.of(event, entryRepository.findMine(eventId, memberId).orElse(null));
    return EventResponse.of(event, entryMethods.get(event.method()), eligibility, eventRepository.hasAlarm(eventId, memberId), entry);
  }

  public void addAlarm(UUID eventId, UUID memberId) {
    EntryEvent event = findEvent(eventId);
    requireNotCanceled(event);
    if (!Instant.now().isBefore(event.opensAt().minus(EntryKeeper.ALARM_BEFORE))) {
      throw new CustomException(ErrorCode.ENTRY_ALARM_CLOSED);
    }
    eventRepository.addAlarm(eventId, memberId);
  }

  public void removeAlarm(UUID eventId, UUID memberId) {
    eventRepository.removeAlarm(eventId, memberId);
  }

  /** 취소하면 자리는 비어 있고, 운영진이 다음 순번에게 넘긴다. 한 번 취소한 행사는 다시 신청할 수 없다 */
  public void cancelEntry(UUID eventId, UUID memberId) {
    EntryEvent event = findEvent(eventId);
    requireNotCanceled(event);
    entryDesk.saveIfPending(eventId, memberId);
    if (event.ended() || !entryWriter.cancel(eventId, memberId)) {
      entryRepository.findMine(eventId, memberId).orElseThrow(this::notFound);
      throw new CustomException(ErrorCode.ENTRY_NOT_CANCELABLE);
    }
  }

  public EventTicketResponse getTicket(UUID eventId, UUID memberId) {
    requireNotCanceled(findEvent(eventId));
    entryDesk.saveIfPending(eventId, memberId);
    MyEntry entry = entryRepository.findMine(eventId, memberId).orElseThrow(this::notFound);
    if (entry.status() != EntryStatus.WON) {
      throw new CustomException(entry.status() == EntryStatus.RECEIVED ? ErrorCode.ENTRY_ALREADY_RECEIVED : ErrorCode.ENTRY_NOT_WON);
    }
    Member member = memberService.getMember(memberId);
    Instant now = Instant.now();
    Instant expiresAt = now.plus(TICKET_LIFETIME).truncatedTo(ChronoUnit.SECONDS);
    return new EventTicketResponse(now, entryTickets.issue(entry.id(), expiresAt), expiresAt, member.getName(), member.getMajor());
  }

  private List<EventSummaryResponse> toSummaries(List<EntryEvent> events, UUID memberId) {
    Map<UUID, MyEntry> entries = findEntries(events, memberId);
    return events.stream().map(event -> toSummary(event, entries.get(event.id()))).toList();
  }

  private Map<UUID, MyEntry> findEntries(List<EntryEvent> events, UUID memberId) {
    return entryRepository.findMine(events.stream().map(EntryEvent::id).toList(), memberId).stream()
        .collect(Collectors.toMap(MyEntry::eventId, Function.identity()));
  }

  private EventSummaryResponse toSummary(EntryEvent event, MyEntry entry) {
    return EventSummaryResponse.of(event, entryMethods.get(event.method()), MyEntryResponse.of(event, entry));
  }

  // 여는 시각에 몰려도 행사 정보는 메모리에서 준다
  private EntryEvent findEvent(UUID eventId) {
    return entryDesk.findEvent(eventId).or(() -> eventRepository.find(eventId)).orElseThrow(this::notFound);
  }

  private void requireNotCanceled(EntryEvent event) {
    if (event.canceled()) {
      throw new CustomException(ErrorCode.ENTRY_EVENT_CANCELED);
    }
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
