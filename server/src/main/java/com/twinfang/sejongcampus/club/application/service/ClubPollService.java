package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.request.ClubPollRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubPersonResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubPollResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubPollResponse.Option;
import com.twinfang.sejongcampus.club.application.dto.response.ClubPollResponse.People;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRemindedResponse;
import com.twinfang.sejongcampus.club.application.service.ClubAccess.Viewer;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.PersonState;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPollRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPollRepository.OptionRow;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPollRepository.PollRow;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPollRepository.VoterRow;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.notification.application.service.GroupNotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 동아리의 투표. 바꾸거나 고르는 일은 동아리를 잠그고 차례로 한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubPollService {

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubPollRepository pollRepository;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public Page<ClubPollResponse> getPolls(UUID clubId, UUID memberId, int page, int size) {
    return getPolls(clubId, clubAccess.asMember(clubId, memberId), page, size);
  }

  @Transactional(readOnly = true)
  public ClubPollResponse getPoll(UUID clubId, UUID id, UUID memberId) {
    return getPoll(clubId, id, clubAccess.asMember(clubId, memberId));
  }

  /** 전에 고른 것을 지우고 새로 넣는다. 한 사람이 동시에 여러 번 눌러도 마지막 것만 남는다 */
  public void answer(UUID clubId, UUID id, UUID memberId, List<UUID> optionIds) {
    PollRow poll = lockOpen(clubId, id, memberId);
    Set<UUID> chosen = Set.copyOf(optionIds);
    Set<UUID> options = pollRepository.findOptions(clubId, List.of(id), memberId).stream().map(OptionRow::id).collect(Collectors.toSet());
    if (!options.containsAll(chosen)) {
      throw new CustomException(ErrorCode.CLUB_POLL_CHANGED);
    }
    if (!poll.multiple() && chosen.size() > 1) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "하나만 고를 수 있어요.");
    }
    pollRepository.clearVotes(id, memberId);
    pollRepository.vote(chosen, memberId);
  }

  public void cancelAnswer(UUID clubId, UUID id, UUID memberId) {
    lockOpen(clubId, id, memberId);
    pollRepository.clearVotes(id, memberId);
  }

  public UUID create(UUID clubId, UUID managerId, ClubPollRequest request) {
    return create(clubId, clubAccess.asManager(clubId, managerId), request);
  }

  public void update(UUID clubId, UUID id, UUID managerId, ClubPollRequest request) {
    clubAccess.requireManager(clubId, managerId);
    update(clubId, id, request);
  }

  public void close(UUID clubId, UUID id, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    close(clubId, id);
  }

  public void delete(UUID clubId, UUID id, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    delete(clubId, id);
  }

  public ClubRemindedResponse remind(UUID clubId, UUID id, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return remind(clubId, id);
  }

  // 아래는 권한을 부르는 쪽이 확인한다
  Page<ClubPollResponse> getPolls(UUID clubId, Viewer viewer, int page, int size) {
    PageRequest pageable = PageRequest.of(page, size);
    return new PageImpl<>(toResponses(clubId, viewer, pollRepository.findAll(clubId, size, pageable.getOffset()), false), pageable,
        pollRepository.count(clubId));
  }

  List<ClubPollResponse> getOpenPolls(UUID clubId, Viewer viewer, int limit) {
    return toResponses(clubId, viewer, pollRepository.findOpen(clubId, limit), false);
  }

  ClubPollResponse getPoll(UUID clubId, UUID id, Viewer viewer) {
    return toResponses(clubId, viewer, List.of(find(clubId, id)), true).getFirst();
  }

  UUID create(UUID clubId, Viewer manager, ClubPollRequest request) {
    ClubTimes.requireUpcoming(request.closesAt(), null);
    UUID id = pollRepository.create(clubId, request);
    List<UUID> receivers = pollRepository.findPeople(clubId, id).stream().map(PersonState::memberId)
        .filter(it -> !it.equals(manager.memberId())).toList();
    publish(receivers, clubId, id, "CLUB_POLL:" + id, " 투표가 시작됐어요", request.question());
    return id;
  }

  /** 누군가 고른 뒤에는 마감만 바꿀 수 있다 */
  void update(UUID clubId, UUID id, ClubPollRequest request) {
    clubMemberRepository.lock(clubId);
    PollRow poll = find(clubId, id);
    ClubTimes.requireUpcoming(request.closesAt(), poll.closesAt());
    List<String> options = pollRepository.findOptions(clubId, List.of(id), null).stream().map(OptionRow::content).toList();
    boolean changed = !request.question().equals(poll.question()) || !request.options().equals(options)
        || request.multiple() != poll.multiple() || request.anonymous() != poll.anonymous();
    if (changed && poll.answered() > 0) {
      throw new CustomException(ErrorCode.CLUB_POLL_STARTED);
    }
    if (changed) {
      pollRepository.update(id, request);
    }
    if (!ClubTimes.isSame(request.closesAt(), poll.closesAt())) {
      pollRepository.changeClosesAt(id, request.closesAt());
    }
  }

  /** 바로 끝낸다. 이미 끝났으면 그대로 둔다 */
  void close(UUID clubId, UUID id) {
    clubMemberRepository.lock(clubId);
    if (!find(clubId, id).closed()) {
      pollRepository.close(id);
    }
  }

  void delete(UUID clubId, UUID id) {
    clubMemberRepository.lock(clubId);
    find(clubId, id);
    pollRepository.delete(id);
  }

  /** 답하지 않은 사람에게 하루 한 번 다시 알린다 */
  ClubRemindedResponse remind(UUID clubId, UUID id) {
    clubMemberRepository.lock(clubId);
    PollRow poll = find(clubId, id);
    requireOpen(poll);
    LocalDate today = LocalDate.now(ClubTimes.SEOUL);
    if (today.equals(poll.remindedOn())) {
      throw new CustomException(ErrorCode.CLUB_ALREADY_REMINDED);
    }
    List<UUID> waiting = pollRepository.findPeople(clubId, id).stream().filter(it -> !it.done()).map(PersonState::memberId).toList();
    if (!waiting.isEmpty()) {
      pollRepository.markReminded(id, today);
      publish(waiting, clubId, id, "CLUB_POLL_REMIND:" + id + ":" + today, " 투표에 답해 주세요", poll.question());
    }
    return new ClubRemindedResponse(waiting.size());
  }

  String questionOf(UUID clubId, UUID id) {
    return find(clubId, id).question();
  }

  private PollRow lockOpen(UUID clubId, UUID id, UUID memberId) {
    clubMemberRepository.lock(clubId);
    clubAccess.requireMember(clubId, memberId);
    PollRow poll = find(clubId, id);
    requireOpen(poll);
    return poll;
  }

  private void requireOpen(PollRow poll) {
    if (poll.closed()) {
      throw new CustomException(ErrorCode.CLUB_ANSWER_CLOSED);
    }
  }

  /** detailed가 거짓이면 이름을 넣지 않는다. polls는 모두 clubId의 투표다 */
  private List<ClubPollResponse> toResponses(UUID clubId, Viewer viewer, List<PollRow> polls, boolean detailed) {
    if (polls.isEmpty()) {
      return List.of();
    }
    int total = clubMemberRepository.countPeople(clubId);
    Map<UUID, List<OptionRow>> options = pollRepository.findOptions(clubId, polls.stream().map(PollRow::id).toList(), viewer.memberId()).stream()
        .collect(Collectors.groupingBy(OptionRow::pollId));
    return polls.stream().map(poll -> {
      List<OptionRow> rows = options.get(poll.id());
      boolean visible = viewer.manager() || poll.closed() || rows.stream().anyMatch(OptionRow::mine);
      Map<UUID, List<ClubPersonResponse>> voters = detailed && visible && !poll.anonymous() ? findVoters(clubId, poll.id()) : null;
      return new ClubPollResponse(poll.id(), poll.question(), poll.multiple(), poll.anonymous(), poll.closesAt(), poll.closed(),
          poll.createdAt(), total, poll.answered(), visible,
          rows.stream().map(it -> new Option(it.id(), it.content(), it.mine(), visible ? it.count() : null,
              voters == null ? null : voters.getOrDefault(it.id(), List.of()))).toList(),
          viewer.manager() ? poll.remindedOn() : null,
          // 익명 투표에서 이름을 주면 보기마다 늘어난 수와 견줘 무엇을 골랐는지 알 수 있다
          detailed && viewer.manager() && !poll.anonymous() ? findPeople(clubId, poll.id()) : null);
    }).toList();
  }

  private Map<UUID, List<ClubPersonResponse>> findVoters(UUID clubId, UUID id) {
    return pollRepository.findVoters(clubId, id).stream().collect(Collectors.groupingBy(VoterRow::optionId,
        Collectors.mapping(it -> ClubPersonResponse.of(it.studentId(), it.major(), it.name(), it.avatar(), it.photoUrl()), Collectors.toList())));
  }

  private People findPeople(UUID clubId, UUID id) {
    List<PersonState> people = pollRepository.findPeople(clubId, id);
    return new People(ClubPersonResponse.listOf(people, true), ClubPersonResponse.listOf(people, false));
  }

  private void publish(List<UUID> receivers, UUID clubId, UUID id, String key, String title, String body) {
    eventPublisher.publishEvent(new GroupNotificationRequested(receivers, NotificationKind.CLUB_POLL, key,
        clubMemberRepository.getClubName(clubId) + title, body, "/clubs/" + clubId + "/polls/" + id));
  }

  private PollRow find(UUID clubId, UUID id) {
    return pollRepository.find(clubId, id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
