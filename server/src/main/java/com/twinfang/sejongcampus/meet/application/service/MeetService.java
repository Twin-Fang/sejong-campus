package com.twinfang.sejongcampus.meet.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.friend.application.dto.response.FriendResponse;
import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamCandidatesResponse;
import com.twinfang.sejongcampus.groupchat.application.dto.response.TeamCandidatesResponse.CandidateState;
import com.twinfang.sejongcampus.groupchat.application.service.TeamChatService;
import com.twinfang.sejongcampus.meet.application.dto.request.MeetConfirmRequest;
import com.twinfang.sejongcampus.meet.application.dto.request.MeetRequest;
import com.twinfang.sejongcampus.meet.application.dto.response.MeetCandidatesResponse;
import com.twinfang.sejongcampus.meet.application.dto.response.MeetInvitationResponse;
import com.twinfang.sejongcampus.meet.application.dto.response.MeetResponse;
import com.twinfang.sejongcampus.meet.application.dto.response.MeetResponse.ParticipantResponse;
import com.twinfang.sejongcampus.meet.application.dto.response.MeetResponse.RecommendationResponse;
import com.twinfang.sejongcampus.meet.application.dto.response.MeetsResponse;
import com.twinfang.sejongcampus.meet.core.MeetRecommender;
import com.twinfang.sejongcampus.meet.core.MeetTable;
import com.twinfang.sejongcampus.meet.core.MeetTime;
import com.twinfang.sejongcampus.meet.infrastructure.repository.MeetRepository;
import com.twinfang.sejongcampus.meet.infrastructure.repository.MeetRepository.ConfirmedMeet;
import com.twinfang.sejongcampus.meet.infrastructure.repository.MeetRepository.Meet;
import com.twinfang.sejongcampus.meet.infrastructure.repository.MeetRepository.Membership;
import com.twinfang.sejongcampus.meet.infrastructure.repository.MeetRepository.Participant;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.timetable.application.service.TimetableService;
import com.twinfang.sejongcampus.timetable.core.Lecture.Slot;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.Base64;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.TreeSet;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.security.crypto.keygen.Base64StringKeyGenerator;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 되는 시간을 모아 약속 시간을 정하는 방. 바꾸는 일은 방을 먼저 잠그고 확인한다 */
@Service
@RequiredArgsConstructor
public class MeetService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("M월 d일 (E)", Locale.KOREAN);
  private static final Base64StringKeyGenerator CODES = new Base64StringKeyGenerator(Base64.getUrlEncoder().withoutPadding(), 32);
  private static final int MAX_PARTICIPANTS = 50;

  private final MeetRepository meetRepository;
  private final TeamChatService teamChatService;
  private final TimetableService timetableService;
  private final MemberService memberService;
  private final CommunityRestrictionService restrictionService;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional
  public UUID create(UUID memberId, MeetRequest request) {
    restrictionService.requireWritable(memberId);
    UUID id = meetRepository.create(request.name(), memberId, toTable(request, List.of()), CODES.generateKey());
    meetRepository.join(id, memberId);
    return id;
  }

  @Transactional(readOnly = true)
  public MeetsResponse getMeets(UUID memberId) {
    return new MeetsResponse(meetRepository.findAll(memberId, true), meetRepository.findAll(memberId, false));
  }

  // 개설 강의를 학교에서 받아 올 수 있어, 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션을 걸지 않는다
  public MeetResponse getMeet(UUID memberId, UUID id) {
    Meet meet = requireParticipant(meetRepository.find(id), memberId);
    List<Participant> participants = meetRepository.findParticipants(id);
    Map<UUID, Set<LocalDateTime>> slots = participants.stream()
        .collect(Collectors.toMap(Participant::memberId, participant -> Set.copyOf(participant.slots())));
    return new MeetResponse(id, meet.name(), meet.creatorId().equals(memberId), meet.table().dates(),
        MeetTime.format(meet.table().startMinute()), MeetTime.format(meet.table().endMinute()),
        "/meets/join?code=" + meet.inviteCode(), meet.confirmed(),
        participants.stream().map(it -> new ParticipantResponse(it.memberId(), it.name(), it.avatar(), it.photoUrl(), it.memberId().equals(memberId),
            it.responded(), it.slots())).toList(),
        findBusySlots(memberId, meet.table()),
        MeetRecommender.recommend(meet.table(), slots, LocalDateTime.now(SEOUL)).stream()
            .map(it -> new RecommendationResponse(it.time().date(), it.time().startTime(), it.time().endTime(), it.memberIds())).toList());
  }

  /** 이 학생이 참여했고 시간을 정한 약속. 두 날을 모두 포함하고 이른 것부터 준다 */
  @Transactional(readOnly = true)
  public List<ConfirmedMeet> findConfirmed(UUID memberId, LocalDate from, LocalDate to) {
    return meetRepository.findConfirmed(memberId, from, to);
  }

  /** 시간을 정한 뒤에는 이름만 고칠 수 있다 */
  @Transactional
  public void update(UUID memberId, UUID id, MeetRequest request) {
    restrictionService.requireWritable(memberId);
    Meet meet = lockOwned(memberId, id);
    MeetTable table = toTable(request, meet.table().dates());
    if (meet.confirmed() != null && !table.equals(meet.table())) {
      throw new CustomException(ErrorCode.MEET_CONFIRMED);
    }
    meetRepository.update(id, request.name(), table);
  }

  @Transactional
  public void delete(UUID memberId, UUID id) {
    lockOwned(memberId, id);
    meetRepository.delete(id);
  }

  /** 이미 정한 시간을 다시 보내면 알리지 않는다 */
  @Transactional
  public void confirm(UUID memberId, UUID id, MeetConfirmRequest request) {
    Meet meet = lockOwned(memberId, id);
    MeetTime time = new MeetTime(request.date(), request.startTime(), request.endTime());
    if (!meet.table().contains(time.date(), MeetTime.toMinute(time.startTime()), MeetTime.toMinute(time.endTime()))) {
      throw new CustomException(ErrorCode.MEET_CHANGED);
    }
    if (time.equals(meet.confirmed())) {
      return;
    }
    meetRepository.confirm(id, time);
    String key = NotificationKind.MEET_CONFIRMED + ":" + id + ":" + Instant.now().toEpochMilli();
    String body = "%s · %s %s~%s".formatted(meet.name(), DAY.format(time.date()), time.startTime(), time.endTime());
    meetRepository.findMemberships(id).stream().filter(it -> !it.left() && !it.memberId().equals(memberId))
        .forEach(it -> notify(it.memberId(), NotificationKind.MEET_CONFIRMED, key, "약속 시간을 정했어요", body, id));
  }

  @Transactional
  public void cancelConfirmation(UUID memberId, UUID id) {
    lockOwned(memberId, id);
    meetRepository.confirm(id, null);
  }

  @Transactional
  public void saveSlots(UUID memberId, UUID id, List<LocalDateTime> slots) {
    Meet meet = requireParticipant(meetRepository.lockShared(id), memberId);
    if (meet.confirmed() != null) {
      throw new CustomException(ErrorCode.MEET_CONFIRMED);
    }
    Set<LocalDateTime> chosen = new TreeSet<>(slots);
    if (!Set.copyOf(meet.table().slots()).containsAll(chosen)) {
      throw new CustomException(ErrorCode.MEET_CHANGED);
    }
    meetRepository.saveSlots(id, memberId, chosen);
  }

  /** 나가면 고른 시간도 지운다 */
  @Transactional
  public void leave(UUID memberId, UUID id) {
    Meet meet = requireParticipant(meetRepository.lock(id), memberId);
    if (meet.creatorId().equals(memberId)) {
      throw new CustomException(ErrorCode.MEET_OWNER_CANNOT_LEAVE);
    }
    meetRepository.leave(id, memberId);
  }

  @Transactional(readOnly = true)
  public MeetCandidatesResponse getCandidates(UUID memberId, UUID id) {
    requireParticipant(meetRepository.find(id), memberId);
    Map<UUID, CandidateState> states = meetRepository.findMemberships(id).stream()
        .collect(Collectors.toMap(Membership::memberId, it -> it.left() ? CandidateState.LEFT : CandidateState.JOINED));
    TeamCandidatesResponse candidates = teamChatService.getCandidates(memberId, states);
    return new MeetCandidatesResponse(candidates.friends(), candidates.courses(), teamChatService.getTeammates(memberId, states));
  }

  /** 방에 있는 누구나 부른다. 한 명이라도 부를 수 없으면 아무도 부르지 않는다 */
  @Transactional
  public void invite(UUID memberId, UUID id, List<UUID> invitedIds) {
    restrictionService.requireWritable(memberId);
    Meet meet = requireParticipant(meetRepository.lock(id), memberId);
    List<FriendResponse> invited = teamChatService.findInvitable(memberId, invitedIds);
    if (invited.size() != Set.copyOf(invitedIds).size()) {
      throw new CustomException(ErrorCode.MEET_INVITE_UNAVAILABLE);
    }
    Set<UUID> left = meetRepository.findMemberships(id).stream().filter(Membership::left).map(Membership::memberId).collect(Collectors.toSet());
    if (invitedIds.stream().anyMatch(left::contains)) {
      throw new CustomException(ErrorCode.MEET_MEMBER_LEFT);
    }
    String title = memberService.getMember(memberId).getName() + " 님이 약속에 불렀어요";
    invited.stream().filter(it -> meetRepository.join(id, it.memberId()))
        .forEach(it -> notify(it.memberId(), NotificationKind.MEET_INVITED, NotificationKind.MEET_INVITED + ":" + id, title, meet.name(), id));
    requireRoom(id);
  }

  @Transactional(readOnly = true)
  public MeetInvitationResponse getInvitation(UUID memberId, String code) {
    Meet meet = meetRepository.findByCode(code).orElseThrow(this::expired);
    List<Membership> members = meetRepository.findMemberships(meet.id()).stream().filter(it -> !it.left()).toList();
    boolean joined = members.stream().anyMatch(it -> it.memberId().equals(memberId));
    return new MeetInvitationResponse(meet.name(), meet.creatorName(), members.size(), joined ? meet.id() : null);
  }

  /** 나갔던 사람도 링크로는 다시 들어온다 */
  @Transactional
  public UUID join(UUID memberId, String code) {
    UUID id = meetRepository.findByCode(code).map(Meet::id).flatMap(meetRepository::lock).orElseThrow(this::expired).id();
    if (meetRepository.join(id, memberId)) {
      requireRoom(id);
    }
    return id;
  }

  // 방을 잠근 채 넣은 뒤에 세므로 동시에 들어와도 넘지 않는다. 넘으면 넣은 것도 되돌린다
  private void requireRoom(UUID id) {
    if (meetRepository.findMemberships(id).stream().filter(it -> !it.left()).count() > MAX_PARTICIPANTS) {
      throw new CustomException(ErrorCode.MEET_FULL);
    }
  }

  private List<LocalDateTime> findBusySlots(UUID memberId, MeetTable table) {
    Map<LocalDate, List<Slot>> classes = timetableService.findClasses(memberId, table.dates());
    return table.slots().stream().filter(slot -> {
      int start = slot.getHour() * 60 + slot.getMinute();
      return classes.get(slot.toLocalDate()).stream()
          .anyMatch(it -> MeetTime.toMinute(it.start()) < start + MeetTable.SLOT_MINUTES && start < MeetTime.toMinute(it.end()));
    }).toList();
  }

  // 고치는 동안 지나간 날짜는 그대로 둘 수 있다
  private MeetTable toTable(MeetRequest request, List<LocalDate> saved) {
    LocalDate today = LocalDate.now(SEOUL);
    if (request.dates().stream().anyMatch(date -> date.isBefore(today) && !saved.contains(date))) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "오늘부터 고를 수 있어요. 날짜를 다시 골라 주세요.");
    }
    MeetTable table = new MeetTable(List.copyOf(new TreeSet<>(request.dates())),
        MeetTime.toMinute(request.startTime()), MeetTime.toMinute(request.endTime()));
    if (table.startMinute() >= table.endMinute()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "끝나는 시간을 시작하는 시간보다 늦게 골라 주세요.");
    }
    return table;
  }

  private Meet lockOwned(UUID memberId, UUID id) {
    Meet meet = requireParticipant(meetRepository.lock(id), memberId);
    if (!meet.creatorId().equals(memberId)) {
      throw new CustomException(ErrorCode.MEET_OWNER_ONLY);
    }
    return meet;
  }

  // 참여하지 않은 학생에게는 방이 있는지도 알리지 않는다
  private Meet requireParticipant(Optional<Meet> meet, UUID memberId) {
    return meet.filter(it -> meetRepository.isParticipant(it.id(), memberId))
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private void notify(UUID receiverId, NotificationKind kind, String key, String title, String body, UUID meetId) {
    eventPublisher.publishEvent(new NotificationRequested(receiverId, kind, key, title, body, "/meets/" + meetId));
  }

  private CustomException expired() {
    return new CustomException(ErrorCode.MEET_INVITE_EXPIRED);
  }
}
