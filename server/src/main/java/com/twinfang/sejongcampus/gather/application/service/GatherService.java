package com.twinfang.sejongcampus.gather.application.service;

import com.twinfang.sejongcampus.academic.core.AcademicData.CurrentCourse;
import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.chat.core.ChatLeft;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.PostCreateRequest;
import com.twinfang.sejongcampus.community.application.dto.request.PostUpdateRequest;
import com.twinfang.sejongcampus.community.application.service.CommunityPostService;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.coursealias.application.service.SearchQueryService;
import com.twinfang.sejongcampus.gather.application.dto.request.GatherJoinRequest;
import com.twinfang.sejongcampus.gather.application.dto.request.GatherRequest;
import com.twinfang.sejongcampus.gather.application.dto.response.GatherResponse;
import com.twinfang.sejongcampus.gather.application.dto.response.GatherResponse.Applicant;
import com.twinfang.sejongcampus.gather.application.dto.response.GatherResponse.Application;
import com.twinfang.sejongcampus.gather.application.dto.response.GatherResponse.Member;
import com.twinfang.sejongcampus.gather.application.dto.response.GatherResponse.RemovedMember;
import com.twinfang.sejongcampus.gather.application.dto.response.GatherSummaryResponse;
import com.twinfang.sejongcampus.gather.application.dto.response.GatherSummaryResponse.Role;
import com.twinfang.sejongcampus.gather.application.dto.response.TaxiListResponse;
import com.twinfang.sejongcampus.gather.application.dto.response.TaxiListResponse.Nearby;
import com.twinfang.sejongcampus.gather.core.GatherType;
import com.twinfang.sejongcampus.gather.core.TaxiPlace;
import com.twinfang.sejongcampus.gather.infrastructure.repository.GatherRepository;
import com.twinfang.sejongcampus.gather.infrastructure.repository.GatherRepository.Detail;
import com.twinfang.sejongcampus.gather.infrastructure.repository.GatherRepository.Participant;
import com.twinfang.sejongcampus.gather.infrastructure.repository.GatherRepository.Removal;
import com.twinfang.sejongcampus.groupchat.application.service.CourseChatService;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.event.EventListener;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 같이 할 사람을 모으는 글. 커뮤니티 글이라 쓰기 제한과 보이는지는 커뮤니티가 확인한다. 인원을 바꾸는 일은 글을 먼저 잠그고 센다 */
@Service
@RequiredArgsConstructor
@Transactional
public class GatherService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final String FULL_NOTICE = "인원이 모두 모였어요";
  private static final Duration MAX_DEADLINE = Duration.ofDays(365);
  private static final int TAXI_DAYS_AHEAD = 7;
  private static final Duration SIMILAR_GAP = Duration.ofMinutes(30);
  private static final int MAX_TAXIS = 50;

  private final GatherRepository gatherRepository;
  private final CommunityPostService communityPostService;
  private final CommunityRestrictionService restrictionService;
  private final CourseChatService courseChatService;
  private final SearchQueryService searchQueryService;
  private final GatherChat gatherChat;
  private final GatherNotifier gatherNotifier;

  @Transactional(readOnly = true)
  public Page<GatherSummaryResponse> getItems(List<GatherType> types, String query, boolean openOnly, boolean soonFirst, UUID memberId, int page,
      int size) {
    return gatherRepository.findItems(types == null || types.isEmpty() ? List.of(GatherType.values()) : types, searchQueryService.parse(query),
        openOnly, soonFirst, memberId, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public Page<GatherSummaryResponse> getMine(UUID memberId, int page, int size) {
    return gatherRepository.findMine(memberId, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public Page<GatherSummaryResponse> getJoined(UUID memberId, int page, int size) {
    return gatherRepository.findJoined(memberId, PageRequest.of(page, size));
  }

  /** 목록에 없는 곳이면 가까운 곳을 알 수 없어 같은 곳만 준다 */
  @Transactional(readOnly = true)
  public TaxiListResponse getTaxis(String destination, UUID memberId) {
    String wanted = destination.strip();
    Optional<TaxiPlace> place = TaxiPlace.find(wanted);
    Map<String, Integer> distances = place.stream().flatMap(chosen -> Arrays.stream(TaxiPlace.values()).filter(chosen::isNear))
        .collect(Collectors.toMap(TaxiPlace::getLabel, near -> place.get().distanceTo(near)));
    List<GatherSummaryResponse> nearby = distances.isEmpty() ? List.of() : gatherRepository.findTaxis(distances.keySet(), memberId, MAX_TAXIS);
    return new TaxiListResponse(gatherRepository.findTaxis(List.of(wanted), memberId, MAX_TAXIS),
        nearby.stream().map(item -> new Nearby(item, distances.get(item.destination()))).toList());
  }

  /** 새로 올리기 전에 보여 줄, 도착이 같고 앞뒤 30분 안에 떠나는 글 */
  @Transactional(readOnly = true)
  public List<GatherSummaryResponse> getSimilarTaxis(String destination, Instant departsAt, UUID memberId) {
    return gatherRepository.findSimilarTaxis(destination.strip(), departsAt.minus(SIMILAR_GAP), departsAt.plus(SIMILAR_GAP), memberId, MAX_TAXIS)
        .stream().filter(item -> !item.joined() && !item.removed()).toList();
  }

  @Transactional(readOnly = true)
  public GatherResponse getItem(UUID id, UUID memberId) {
    Detail detail = findItem(id, memberId);
    GatherSummaryResponse item = detail.item();
    List<Participant> participants = gatherRepository.findParticipants(id, memberId);
    Map<UUID, String> roles = item.roles().stream().collect(Collectors.toMap(Role::id, Role::name));
    boolean inside = item.mine() || item.joined();
    List<Member> members = !inside && item.approval() ? List.of() : participants.stream().filter(Participant::selected)
        .map(it -> new Member(it.id(), it.name(), it.avatar(), it.photoUrl(), roles.get(it.roleId()), it.memberId().equals(memberId))).toList();
    List<Applicant> applicants = !item.mine() ? List.of() : participants.stream().filter(it -> !it.selected() && !it.blocked())
        .map(it -> new Applicant(it.id(), it.name(), it.avatar(), it.photoUrl(), it.roleId(), it.message(), it.createdAt(),
            it.profileOpen() ? it.memberId() : null)).toList();
    Application application = !item.applied() ? null : participants.stream().filter(it -> it.memberId().equals(memberId)).findFirst()
        .map(it -> new Application(it.roleId(), it.message())).orElse(null);
    List<RemovedMember> removedMembers = !item.mine() ? List.of() : gatherRepository.findRemovals(id, memberId).stream()
        .map(it -> new RemovedMember(it.id(), it.name(), it.avatar(), it.photoUrl(), it.removedAt())).toList();
    return new GatherResponse(item, detail.content(), detail.authorAvatar(), detail.authorPhotoUrl(), members, applicants, application, removedMembers);
  }

  // 만나서 하는 일이라 이름은 늘 학번, 학과, 성까지 보인다
  public UUID create(UUID memberId, GatherRequest request) {
    requireUpcoming(request);
    Term term = null;
    String courseName = null;
    if (request.type() == GatherType.COURSE) {
      CurrentCourse course = courseChatService.findCourses(memberId).stream()
          .filter(it -> it.courseNumber().equals(request.courseNumber()) && it.section().equals(request.section())).findFirst()
          .orElseThrow(() -> new CustomException(ErrorCode.INVALID_REQUEST, "이번 학기에 듣는 과목을 골라 주세요."));
      term = Term.at(LocalDate.now(SEOUL));
      courseName = course.name();
    }
    UUID id = communityPostService.create(memberId,
        new PostCreateRequest(GatherRepository.BOARD_ID, request.title(), request.content(), AuthorDisplay.PARTIAL, null));
    gatherRepository.create(id, request, term, courseName);
    return id;
  }

  public void update(UUID id, UUID memberId, GatherRequest request) {
    gatherRepository.lock(id);
    GatherSummaryResponse saved = requireMine(id, memberId).item();
    if (request.type() != saved.type() || request.approval() != saved.approval()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "종류와 모으는 방법을 바꾸려면 새 글로 올려 주세요.");
    }
    boolean moved = !Objects.equals(request.departure(), saved.departure()) || !Objects.equals(request.destination(), saved.destination());
    if (moved && saved.participantCount() > 1) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "함께 타는 학생이 있어요. 가는 곳을 바꾸려면 새 글로 올려 주세요.");
    }
    // 시간이 지난 글도 다른 내용은 고칠 수 있다
    boolean rescheduled = !request.deadline().equals(saved.deadline());
    if (rescheduled) {
      requireUpcoming(request);
    }
    requireRoom(id, memberId, saved, request);
    communityPostService.update(id, memberId, new PostUpdateRequest(GatherRepository.BOARD_ID, request.title(), request.content(), null));
    gatherRepository.update(id, request);
    gatherChat.rename(id, GatherChat.titleOf(request.type(), request.title(), request.destination()));
    if (request.type().isMeeting() && (rescheduled || !request.place().equals(saved.place()))) {
      gatherChat.notice(id, "글쓴이가 만나는 때나 곳을 바꿨어요. 글에서 확인해 보세요");
    }
  }

  /** 글쓴이가 모집을 마친다. 다시 열 수 없다 */
  public void close(UUID id, UUID memberId) {
    gatherRepository.lock(id);
    finish(requireMine(id, memberId).item(), memberId, "글쓴이가 모집을 마쳤어요");
  }

  /** 바로 참여하는 글이면 함께하게 되고, 지원받는 글이면 글쓴이가 고를 때까지 기다린다. 글쓴이가 내보낸 학생은 글쓴이가 풀기 전에는 이 글에 다시 들어오지 못한다 */
  public void join(UUID id, UUID memberId, GatherJoinRequest request) {
    restrictionService.requireWritable(memberId);
    gatherRepository.lock(id);
    Detail detail = findItem(id, memberId);
    GatherSummaryResponse item = detail.item();
    if (item.mine()) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    if (item.joined() || item.applied()) {
      return;
    }
    if (item.removed()) {
      throw new CustomException(ErrorCode.GATHER_REMOVED);
    }
    if (item.closed()) {
      throw new CustomException(ErrorCode.MARKET_CLOSED);
    }
    requireRole(item, request.roleId());
    if (item.approval() && request.message().isEmpty()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "글쓴이에게 한마디를 적어 주세요.");
    }
    gatherRepository.join(id, memberId, request, !item.approval());
    if (item.approval()) {
      gatherNotifier.applied(detail.authorId(), item, memberId);
      return;
    }
    gatherChat.enter(detail, memberId);
    if (item.participantCount() + 1 >= item.capacity()) {
      gatherChat.notice(id, FULL_NOTICE);
      gatherNotifier.full(detail.authorId(), item, memberId);
    } else {
      gatherNotifier.joined(detail.authorId(), item, memberId);
    }
  }

  // 글이 숨겨지거나 끝나도 빠질 수 있다
  public void leave(UUID id, UUID memberId) {
    gatherRepository.lock(id);
    if (gatherRepository.leave(id, memberId)) {
      gatherChat.remove(id, memberId);
    }
  }

  // 단체방에서 나가면 참여도 취소한다. 글쓴이는 참여자가 아니어서 글이 그대로 남는다
  @EventListener
  public void leave(ChatLeft left) {
    if (left.kind() == ChatRoomKind.GATHER_GROUP) {
      gatherRepository.lock(left.targetId());
      gatherRepository.leave(left.targetId(), left.memberId());
    }
  }

  /** 나눠서 고를 수 있다. 모집 마감이 지나도 글쓴이가 마치기 전에는 고를 수 있고, 만나는 시각이 지나면 고를 수 없다 */
  public void select(UUID id, UUID memberId, Set<UUID> applicantIds) {
    restrictionService.requireWritable(memberId);
    gatherRepository.lock(id);
    Detail detail = requireMine(id, memberId);
    GatherSummaryResponse item = detail.item();
    if (item.finished() || hasMet(item)) {
      throw new CustomException(ErrorCode.MARKET_CLOSED, "모집을 마친 글이에요.");
    }
    List<Participant> waiting = gatherRepository.findParticipants(id, memberId).stream().filter(it -> !it.selected()).toList();
    List<Participant> chosen = waiting.stream().filter(it -> applicantIds.contains(it.id())).toList();
    if (chosen.size() != applicantIds.size()) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND, "지원을 취소한 학생이 있어요. 지원한 학생을 다시 확인해 주세요.");
    }
    Map<UUID, Long> chosenByRole = chosen.stream().filter(it -> it.roleId() != null)
        .collect(Collectors.groupingBy(Participant::roleId, Collectors.counting()));
    if (item.participantCount() + chosen.size() > item.capacity()
        || item.roles().stream().anyMatch(role -> role.count() + chosenByRole.getOrDefault(role.id(), 0L) > role.capacity())) {
      throw new CustomException(ErrorCode.GATHER_FULL);
    }
    gatherRepository.select(applicantIds);
    chosen.forEach(it -> {
      gatherChat.enter(detail, it.memberId());
      gatherNotifier.selected(it.memberId(), item);
    });
    if (item.participantCount() + chosen.size() == item.capacity()) {
      gatherChat.notice(id, FULL_NOTICE);
      gatherNotifier.notSelected(waiting.stream().filter(it -> !chosen.contains(it)).toList(), item);
    }
  }

  /** 글쓴이가 함께하는 학생을 내보낸다. participantId는 회원이 아니라 참여의 id다. 모집을 마쳐도 내보낼 수 있고, 만나는 시각이 지나면 내보낼 수 없다 */
  public void remove(UUID id, UUID memberId, UUID participantId) {
    gatherRepository.lock(id);
    GatherSummaryResponse item = requireMine(id, memberId).item();
    if (hasMet(item)) {
      throw new CustomException(ErrorCode.MARKET_CLOSED, "만나는 시각이 지나서 이제 내보낼 수 없어요.");
    }
    UUID removedId = gatherRepository.findParticipants(id, memberId).stream().filter(it -> it.selected() && it.id().equals(participantId))
        .map(Participant::memberId).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND, "이미 나간 학생이에요. 함께하는 학생을 다시 확인해 주세요."));
    gatherRepository.leave(id, removedId);
    long removalId = gatherRepository.recordRemoval(id, removedId);
    gatherChat.remove(id, removedId);
    gatherNotifier.removed(removedId, item, removalId);
  }

  /** 글쓴이가 내보낸 학생을 다시 참여하거나 지원할 수 있게 푼다. 저절로 함께하게 되지는 않는다. 다시 모을 수 없는 글이면 풀 수 없다 */
  public void restore(UUID id, UUID memberId, long removalId) {
    gatherRepository.lock(id);
    GatherSummaryResponse item = requireMine(id, memberId).item();
    if (item.finished() || hasMet(item)) {
      throw new CustomException(ErrorCode.MARKET_CLOSED, "모집을 마친 글이에요.");
    }
    Removal removal = gatherRepository.findRemovals(id, memberId).stream().filter(it -> it.id() == removalId).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND, "이미 풀었거나 탈퇴한 학생이에요. 내보낸 학생을 다시 확인해 주세요."));
    gatherRepository.restore(removalId);
    gatherNotifier.restored(removal.memberId(), item, removalId);
  }

  public UUID openChat(UUID id, UUID memberId) {
    gatherRepository.lock(id);
    return gatherChat.openFor(findItem(id, memberId), memberId);
  }

  public void delete(UUID id, UUID memberId) {
    gatherRepository.lock(id);
    requireMine(id, memberId);
    communityPostService.delete(id, memberId);
    gatherChat.notice(id, "글쓴이가 글을 지웠어요. 대화는 이어서 할 수 있어요");
  }

  /** 이미 끝냈으면 그대로 둔다. 글을 잠근 뒤에 부른다. viewerId는 관리자면 null이다 */
  void finish(GatherSummaryResponse item, UUID viewerId, String notice) {
    if (item.finished()) {
      return;
    }
    gatherRepository.finish(item.id());
    gatherChat.notice(item.id(), notice);
    gatherNotifier.notSelected(gatherRepository.findParticipants(item.id(), viewerId).stream().filter(it -> !it.selected())
        .toList(), item);
  }

  private boolean hasMet(GatherSummaryResponse item) {
    return item.type().isMeeting() && !item.deadline().isAfter(Instant.now());
  }

  private void requireRole(GatherSummaryResponse item, UUID roleId) {
    if (!item.type().hasRoles()) {
      if (roleId != null) {
        throw new CustomException(ErrorCode.INVALID_REQUEST);
      }
      return;
    }
    Role role = item.roles().stream().filter(it -> it.id().equals(roleId)).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.INVALID_REQUEST, "해보고 싶은 역할을 골라 주세요."));
    if (role.count() >= role.capacity()) {
      throw new CustomException(ErrorCode.GATHER_FULL, "이 역할은 자리가 모두 찼어요. 다른 역할을 골라 주세요.");
    }
  }

  // 이미 함께하는 학생보다 인원을 줄이거나, 지원한 학생이 있는 역할을 지울 수 없다
  private void requireRoom(UUID id, UUID memberId, GatherSummaryResponse saved, GatherRequest request) {
    if (request.capacity() < saved.participantCount()) {
      throw new CustomException(ErrorCode.INVALID_REQUEST,
          "이미 " + saved.participantCount() + "명이 모였어요. 인원을 " + saved.participantCount() + "명 이상으로 정해 주세요.");
    }
    Set<UUID> taken = gatherRepository.findParticipants(id, memberId).stream().map(Participant::roleId).filter(Objects::nonNull)
        .collect(Collectors.toSet());
    for (Role role : saved.roles()) {
      int capacity = request.roles().stream().filter(it -> it.name().equals(role.name())).findFirst().map(GatherRequest.Role::capacity).orElse(0);
      if (capacity == 0 && taken.contains(role.id())) {
        throw new CustomException(ErrorCode.INVALID_REQUEST, "'" + role.name() + "'에 지원한 학생이 있어요. 이 역할은 그대로 둬 주세요.");
      }
      if (capacity < role.count()) {
        throw new CustomException(ErrorCode.INVALID_REQUEST,
            "'" + role.name() + "'에 이미 " + role.count() + "명이 함께해요. " + role.count() + "명 이상으로 정해 주세요.");
      }
    }
  }

  private void requireUpcoming(GatherRequest request) {
    Instant now = Instant.now();
    if (request.type() == GatherType.TAXI) {
      Instant end = LocalDate.now(SEOUL).plusDays(TAXI_DAYS_AHEAD + 1).atStartOfDay(SEOUL).toInstant();
      if (!request.deadline().isAfter(now) || !request.deadline().isBefore(end)) {
        throw new CustomException(ErrorCode.INVALID_REQUEST, "택시는 지금부터 일주일 뒤까지 올릴 수 있어요.");
      }
    } else if (!request.deadline().isAfter(now) || request.deadline().isAfter(now.plus(MAX_DEADLINE))) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "지금부터 1년 안의 날짜와 시간을 골라 주세요.");
    }
  }

  private Detail requireMine(UUID id, UUID memberId) {
    Detail detail = findItem(id, memberId);
    if (!detail.item().mine()) {
      throw new CustomException(ErrorCode.FORBIDDEN);
    }
    return detail;
  }

  private Detail findItem(UUID id, UUID memberId) {
    return gatherRepository.findItem(id, memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
