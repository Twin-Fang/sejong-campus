package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.request.ClubEventRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventFormResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventResponse.Attendee;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventResponse.Counts;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventResponse.EventClub;
import com.twinfang.sejongcampus.club.application.dto.response.ClubEventResponse.People;
import com.twinfang.sejongcampus.club.application.dto.response.ClubPersonResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.application.dto.response.MyEventApplicationResponse;
import com.twinfang.sejongcampus.club.application.service.ClubAccess.Viewer;
import com.twinfang.sejongcampus.club.core.ClubEventStatus;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository.AttendeeRow;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository.CountRow;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository.EventClubRow;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubEventRepository.EventRow;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.PersonRow;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.notification.application.service.GroupNotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 동아리의 행사와 참석 답. 여는 동아리가 다른 동아리를 초대하고, 수락한 동아리의 부원도 보고 답한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubEventService {

  private static final int MAX_INVITED = 20;
  private static final String CREATED = " 행사가 새로 올라왔어요";

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubRepository clubRepository;
  private final ClubEventRepository eventRepository;
  private final ClubEventForms eventForms;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public Page<ClubEventResponse> getEvents(UUID clubId, UUID memberId, boolean past, int page, int size) {
    return getEvents(clubId, clubAccess.asMember(clubId, memberId), past, page, size);
  }

  @Transactional(readOnly = true)
  public ClubEventResponse getEvent(UUID clubId, UUID id, UUID memberId) {
    return getEvent(clubId, id, clubAccess.asMember(clubId, memberId));
  }

  /** 답은 바꿀 수 있고, 여러 동아리에 속해도 하나다. 신청서로 받는 행사는 참석하지 않는다고만 답한다 */
  public void answer(UUID clubId, UUID id, UUID memberId, boolean attending) {
    requireAnswerOpen(lockJoined(clubId, id, memberId));
    if (eventForms.exists(id)) {
      if (attending) {
        throw new CustomException(ErrorCode.CLUB_EVENT_FORM_NEEDED);
      }
      if (eventForms.findMine(List.of(id), memberId).containsKey(id)) {
        throw new CustomException(ErrorCode.CLUB_EVENT_CANCEL_APPLICATION);
      }
    }
    eventRepository.answer(id, memberId, attending);
  }

  public UUID create(UUID clubId, UUID managerId, ClubEventRequest request) {
    return create(clubId, clubAccess.asManager(clubId, managerId), request);
  }

  public void update(UUID clubId, UUID id, UUID managerId, ClubEventRequest request) {
    update(clubId, id, clubAccess.asManager(clubId, managerId), request);
  }

  public void cancel(UUID clubId, UUID id, UUID managerId) {
    cancel(clubId, id, clubAccess.asManager(clubId, managerId));
  }

  public void delete(UUID clubId, UUID id, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    delete(clubId, id);
  }

  public ClubRemindedResponse remind(UUID clubId, UUID id, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return remind(clubId, id);
  }

  public void invite(UUID clubId, UUID id, UUID managerId, List<UUID> clubIds) {
    clubAccess.requireManager(clubId, managerId);
    invite(clubId, id, clubIds);
  }

  public void removeClub(UUID clubId, UUID id, UUID invitedClubId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    removeClub(clubId, id, invitedClubId);
  }

  public void answerInvitation(UUID clubId, UUID id, UUID managerId, boolean accepted) {
    answerInvitation(clubId, id, clubAccess.asManager(clubId, managerId), accepted);
  }

  // 아래는 권한을 부르는 쪽이 확인한다
  Page<ClubEventResponse> getEvents(UUID clubId, Viewer viewer, boolean past, int page, int size) {
    PageRequest pageable = PageRequest.of(page, size);
    List<EventRow> events = eventRepository.findAll(clubId, viewer.memberId(), viewer.manager(), past, size, pageable.getOffset());
    return new PageImpl<>(toResponses(clubId, viewer, events, null), pageable, eventRepository.count(clubId, viewer.manager(), past));
  }

  ClubEventResponse getEvent(UUID clubId, UUID id, Viewer viewer) {
    EventRow event = eventRepository.find(clubId, id, viewer.memberId(), viewer.manager()).orElseThrow(this::notFound);
    boolean named = viewer.manager() && event.answerable() && event.status().isJoined();
    return toResponses(clubId, viewer, List.of(event), named ? findPeople(clubId, event) : null).getFirst();
  }

  UUID create(UUID clubId, Viewer manager, ClubEventRequest request) {
    requireTimes(request, null);
    UUID id = eventRepository.create(clubId, request);
    eventForms.create(id, request.form());
    notifyAll(clubId, id, manager, createdKey(id), CREATED, describe(request.name(), request.startsAt(), request.place()));
    return id;
  }

  /** 시간이나 장소가 바뀌었을 때만 알린다. 이미 지난 행사는 알리지 않는다 */
  void update(UUID clubId, UUID id, Viewer manager, ClubEventRequest request) {
    EventRow event = lockHosted(clubId, id);
    requireNotCanceled(event);
    requireTimes(request, event);
    eventForms.change(id, request.form());
    eventRepository.update(id, request);
    boolean moved = !ClubTimes.isSame(request.startsAt(), event.startsAt()) || !ClubTimes.isSame(request.endsAt(), event.endsAt());
    boolean replaced = !Objects.equals(request.place(), event.place());
    if ((moved || replaced) && request.startsAt().isAfter(Instant.now())) {
      String changed = moved && replaced ? "시간과 장소가" : moved ? "시간이" : "장소가";
      notifyAll(clubId, id, manager, changeKey(id), " 행사 " + changed + " 바뀌었어요",
          describe(request.name(), request.startsAt(), request.place()));
    }
  }

  /** 취소한 행사는 취소됐다고 남는다 */
  void cancel(UUID clubId, UUID id, Viewer manager) {
    EventRow event = lockHosted(clubId, id);
    requireNotCanceled(event);
    eventRepository.cancel(id);
    if (!event.over()) {
      notifyAll(clubId, id, manager, changeKey(id), " 행사가 취소됐어요", describe(event.name(), event.startsAt(), event.place()));
    }
  }

  // 올 사람이 모르는 채로 사라지지 않게, 다가오는 행사는 먼저 취소해 알린다
  void delete(UUID clubId, UUID id) {
    EventRow event = lockHosted(clubId, id);
    if (!event.canceled() && !event.over()) {
      throw new CustomException(ErrorCode.CLUB_EVENT_CANCEL_FIRST);
    }
    eventForms.deleteFiles(id);
    eventRepository.delete(id);
  }

  /** 우리 동아리에서 답하지 않은 사람에게 하루 한 번 다시 알린다 */
  ClubRemindedResponse remind(UUID clubId, UUID id) {
    clubMemberRepository.lock(clubId);
    EventRow event = find(clubId, id, false);
    requireAnswerOpen(event);
    LocalDate today = LocalDate.now(ClubTimes.SEOUL);
    if (today.equals(event.remindedOn())) {
      throw new CustomException(ErrorCode.CLUB_ALREADY_REMINDED);
    }
    List<UUID> waiting = eventRepository.findPeople(id, clubId).stream()
        .filter(it -> it.clubId().equals(clubId) && it.attending() == null).map(AttendeeRow::memberId).toList();
    if (!waiting.isEmpty()) {
      eventRepository.markReminded(id, clubId, today);
      publish(waiting, clubId, id, "CLUB_EVENT_REMIND:" + id + ":" + today,
          findHost(id).name() + (eventForms.exists(id) ? " 행사의 참석 신청서를 써 주세요" : " 행사에 오는지 알려 주세요"),
          describe(event.name(), event.startsAt(), event.place()));
    }
    return new ClubRemindedResponse(waiting.size());
  }

  /** 이미 초대한 동아리는 그대로 둔다. 거절한 동아리는 다시 초대할 수 있다 */
  void invite(UUID clubId, UUID id, List<UUID> clubIds) {
    EventRow event = lockHosted(clubId, id);
    requireOngoing(event);
    Set<UUID> requested = Set.copyOf(clubIds);
    if (requested.contains(clubId) || clubRepository.findAllById(requested).size() != requested.size()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "초대할 동아리를 다시 골라 주세요.");
    }
    List<UUID> invited = requested.stream().sorted().filter(it -> eventRepository.invite(id, it)).toList();
    long guests = eventRepository.findClubs(List.of(id)).stream()
        .filter(it -> it.status() == ClubEventStatus.PENDING || it.status() == ClubEventStatus.ACCEPTED).count();
    if (guests > MAX_INVITED) {
      throw new CustomException(ErrorCode.CLUB_EVENT_CLUBS_FULL);
    }
    String title = clubMemberRepository.getClubName(clubId) + " 행사에 초대받았어요";
    String body = describe(event.name(), event.startsAt(), event.place());
    // 거절한 동아리를 다시 초대해도 알리도록 key를 매번 새로 만든다
    invited.forEach(it -> publish(clubMemberRepository.findManagerPeople(it).stream().map(PersonRow::memberId).toList(), it, id,
        "CLUB_EVENT_INVITE:" + UUID.randomUUID(), title, body));
  }

  void removeClub(UUID clubId, UUID id, UUID invitedClubId) {
    lockHosted(clubId, id);
    if (!eventRepository.removeClub(id, invitedClubId)) {
      throw notFound();
    }
    eventRepository.deleteLeftAnswers(id);
  }

  /** 초대받은 동아리가 수락하거나 거절한다. 수락한 뒤에 거절하면 행사에서 빠지고 그 동아리만의 답은 지운다 */
  void answerInvitation(UUID clubId, UUID id, Viewer manager, boolean accepted) {
    clubMemberRepository.lock(clubId);
    eventRepository.lock(id);
    EventRow event = find(clubId, id, true);
    if (event.status() == ClubEventStatus.HOST) {
      throw notFound();
    }
    if (!accepted) {
      eventRepository.changeStatus(id, clubId, ClubEventStatus.DECLINED);
      eventRepository.deleteLeftAnswers(id);
      return;
    }
    if (event.status() == ClubEventStatus.ACCEPTED) {
      return;
    }
    requireOngoing(event);
    eventRepository.changeStatus(id, clubId, ClubEventStatus.ACCEPTED);
    // 여는 동아리의 사람은 이미 알고 있고, 다른 동아리로 받은 학생은 key가 같아 다시 받지 않는다
    EventClubRow host = findHost(id);
    List<UUID> receivers = eventRepository.findPeople(id, host.clubId()).stream()
        .filter(it -> it.clubId().equals(clubId)).map(AttendeeRow::memberId).filter(it -> !it.equals(manager.memberId())).toList();
    publish(receivers, clubId, id, createdKey(id), host.name() + CREATED, describe(event.name(), event.startsAt(), event.place()));
  }

  String nameOf(UUID clubId, UUID id) {
    return find(clubId, id, true).name();
  }

  private People findPeople(UUID clubId, EventRow event) {
    List<AttendeeRow> all = eventRepository.findPeople(event.id(), clubId);
    List<AttendeeRow> own = all.stream().filter(it -> it.clubId().equals(clubId)).toList();
    List<AttendeeRow> attending = event.status() == ClubEventStatus.HOST ? all : own;
    return new People(toAttendees(attending, true), toAttendees(own, false), toAttendees(own, null));
  }

  private List<Attendee> toAttendees(List<AttendeeRow> rows, Boolean attending) {
    return rows.stream().filter(it -> Objects.equals(it.attending(), attending))
        .map(it -> new Attendee(ClubPersonResponse.of(it.studentId(), it.major(), it.name(), it.avatar(), it.photoUrl()), it.clubName())).toList();
  }

  private List<ClubEventResponse> toResponses(UUID clubId, Viewer viewer, List<EventRow> events, People people) {
    if (events.isEmpty()) {
      return List.of();
    }
    List<UUID> ids = events.stream().map(EventRow::id).toList();
    Map<UUID, List<EventClubRow>> clubs = eventRepository.findClubs(ids).stream().collect(Collectors.groupingBy(EventClubRow::eventId));
    Map<UUID, CountRow> counts = eventRepository.findCounts(ids).stream().collect(Collectors.toMap(CountRow::eventId, Function.identity()));
    Map<UUID, ClubEventFormResponse> forms = eventForms.find(ids);
    Map<UUID, MyEventApplicationResponse> mine = viewer.memberId() == null ? Map.of() : eventForms.findMine(ids, viewer.memberId());
    return events.stream().map(event -> {
      boolean counted = event.answerable() && event.status().isJoined();
      boolean hosting = viewer.manager() && event.status() == ClubEventStatus.HOST;
      List<EventClub> shown = clubs.get(event.id()).stream()
          .filter(it -> hosting || it.status().isJoined() || it.clubId().equals(clubId))
          .map(it -> new EventClub(it.clubId(), it.name(), it.status(), counted && it.status().isJoined() ? it.attending() : null)).toList();
      CountRow count = counts.get(event.id());
      return new ClubEventResponse(event.id(), event.name(), event.place(), event.startsAt(), event.endsAt(), event.description(),
          event.canceled(), event.answerable(), event.answerUntil(), event.status().isJoined() && event.isAnswerOpen(),
          event.answerable() ? event.myAttending() : null, event.status(), shown,
          counted && count != null ? new Counts(count.total(), count.attending(), count.absent()) : null,
          viewer.manager() ? event.remindedOn() : null, people,
          forms.get(event.id()), mine.get(event.id()), hosting && people != null && forms.containsKey(event.id()) ? eventForms.review(event.id()) : null);
    }).toList();
  }

  // 만들거나 바꾼 운영진을 빼고 함께하는 모든 동아리에 알린다. 여러 동아리에 속한 사람도 하나만 받고, 자기 동아리의 화면을 연다
  private void notifyAll(UUID hostId, UUID id, Viewer manager, String key, String title, String body) {
    String fullTitle = clubMemberRepository.getClubName(hostId) + title;
    eventRepository.findPeople(id, hostId).stream().filter(it -> !it.memberId().equals(manager.memberId()))
        .collect(Collectors.groupingBy(AttendeeRow::clubId, Collectors.mapping(AttendeeRow::memberId, Collectors.toList())))
        .forEach((clubId, receivers) -> publish(receivers, clubId, id, key, fullTitle, body));
  }

  void publish(List<UUID> receivers, UUID clubId, UUID id, String key, String title, String body) {
    eventPublisher.publishEvent(new GroupNotificationRequested(receivers, NotificationKind.CLUB_EVENT, key, title, body,
        "/clubs/" + clubId + "/events/" + id));
  }

  // 여는 동아리가 맨 앞이다
  EventClubRow findHost(UUID id) {
    return eventRepository.findClubs(List.of(id)).getFirst();
  }

  private String createdKey(UUID id) {
    return "CLUB_EVENT:" + id;
  }

  private String changeKey(UUID id) {
    return "CLUB_EVENT_CHANGED:" + id + ":" + Instant.now().toEpochMilli();
  }

  String describe(String name, Instant startsAt, String place) {
    return Stream.of(name, ClubTimes.format(startsAt), place).filter(Objects::nonNull).collect(Collectors.joining(" · "));
  }

  private void requireTimes(ClubEventRequest request, EventRow saved) {
    ClubTimes.requireUpcoming(request.startsAt(), saved == null ? null : saved.startsAt());
    ClubTimes.requireUpcoming(request.endsAt(), saved == null ? null : saved.endsAt());
    ClubTimes.requireUpcoming(request.answerUntil(), saved == null ? null : saved.answerUntil());
  }

  void requireAnswerOpen(EventRow event) {
    requireNotCanceled(event);
    if (!event.isAnswerOpen()) {
      throw new CustomException(ErrorCode.CLUB_ANSWER_CLOSED);
    }
  }

  void requireNotCanceled(EventRow event) {
    if (event.canceled()) {
      throw new CustomException(ErrorCode.CLUB_EVENT_CANCELED);
    }
  }

  private void requireOngoing(EventRow event) {
    requireNotCanceled(event);
    if (event.over()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "이미 끝난 행사예요. 새 행사를 만들어 초대해 주세요.");
    }
  }

  /** 부원이 답하거나 신청하기 전에 부른다 */
  EventRow lockJoined(UUID clubId, UUID id, UUID memberId) {
    clubMemberRepository.lock(clubId);
    clubAccess.requireMember(clubId, memberId);
    eventRepository.lock(id);
    return find(clubId, id, false);
  }

  EventRow lockHosted(UUID clubId, UUID id) {
    clubMemberRepository.lock(clubId);
    eventRepository.lock(id);
    return getHosted(clubId, id);
  }

  EventRow getHosted(UUID clubId, UUID id) {
    EventRow event = find(clubId, id, true);
    if (event.status() != ClubEventStatus.HOST) {
      throw new CustomException(ErrorCode.CLUB_EVENT_HOST_ONLY);
    }
    return event;
  }

  /** withPending이 거짓이면 아직 수락하지 않은 행사는 없는 것으로 본다 */
  private EventRow find(UUID clubId, UUID id, boolean withPending) {
    return eventRepository.find(clubId, id, null, withPending).orElseThrow(this::notFound);
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
