package com.twinfang.sejongcampus.friend.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatRoomService;
import com.twinfang.sejongcampus.chat.core.ChatEntrant;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityModerationService;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.core.MemberBlocked;
import com.twinfang.sejongcampus.friend.application.dto.response.FriendCodeResponse;
import com.twinfang.sejongcampus.friend.application.dto.response.FriendRequestsResponse;
import com.twinfang.sejongcampus.friend.application.dto.response.FriendResponse;
import com.twinfang.sejongcampus.friend.core.FriendRelation;
import com.twinfang.sejongcampus.friend.infrastructure.repository.FriendCodeRepository;
import com.twinfang.sejongcampus.friend.infrastructure.repository.FriendRepository;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.core.AdmissionYear;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Base64;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 친구 요청과 친구 사이. 바꾸는 일은 두 회원을 먼저 잠그고 사이를 확인한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class FriendService {

  private static final int MAX_SEARCH_RESULTS = 20;
  private static final int CODE_BYTES = 32;
  private static final Duration CODE_LIFETIME = Duration.ofMinutes(10);
  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final SecureRandom random = new SecureRandom();
  private final FriendRepository friendRepository;
  private final FriendCodeRepository friendCodeRepository;
  private final FriendSearchLimiter searchLimiter;
  private final MemberService memberService;
  private final CommunityModerationService moderationService;
  private final ChatRoomService chatRoomService;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public boolean areFriends(UUID first, UUID second) {
    return friendRepository.isAccepted(pairId(first, second));
  }

  @Transactional(readOnly = true)
  public List<UUID> findFriendIds(UUID memberId) {
    return friendRepository.findFriendIds(memberId);
  }

  /** 이 가운데 지금 말을 걸 수 있는 학생. 차단한 사이와 이용이 정지된 학생은 빠진다 */
  @Transactional(readOnly = true)
  public List<FriendResponse> findReachable(UUID memberId, Collection<UUID> otherIds) {
    return otherIds.isEmpty() ? List.of() : friendRepository.findReachable(memberId, otherIds);
  }

  @Transactional(readOnly = true)
  public List<FriendResponse> getFriends(UUID memberId) {
    return friendRepository.findFriends(memberId);
  }

  @Transactional(readOnly = true)
  public FriendRequestsResponse getRequests(UUID memberId) {
    List<FriendResponse> requests = friendRepository.findRequests(memberId);
    return new FriendRequestsResponse(filter(requests, FriendRelation.RECEIVED), filter(requests, FriendRelation.REQUESTED));
  }

  /** 학번이나 이름의 전체가 같은 학생. 찾지 못한 이유는 알리지 않는다 */
  public List<FriendResponse> search(UUID memberId, String keyword) {
    searchLimiter.check(memberId);
    return friendRepository.search(memberId, keyword.strip(), MAX_SEARCH_RESULTS);
  }

  /** 상대가 먼저 요청했으면 바로 친구가 된다 */
  public FriendResponse request(UUID memberId, UUID otherId) {
    FriendResponse other = lockReachable(memberId, otherId, ErrorCode.FRIEND_UNAVAILABLE);
    if (other.relation() == FriendRelation.RECEIVED) {
      return connect(memberId, otherId);
    }
    if (other.relation() == FriendRelation.NONE) {
      if (!memberService.getMember(otherId).isSearchable()) {
        throw new CustomException(ErrorCode.FRIEND_UNAVAILABLE);
      }
      friendRepository.request(pairId(memberId, otherId), memberId, otherId);
      sendNotification(otherId, memberId, NotificationKind.FRIEND_REQUEST, " 님이 친구 요청을 보냈어요");
    }
    return friendRepository.findReachable(memberId, otherId).orElseThrow();
  }

  public FriendResponse accept(UUID memberId, UUID otherId) {
    FriendResponse other = lockReachable(memberId, otherId, ErrorCode.FRIEND_REQUEST_GONE);
    return switch (other.relation()) {
      case RECEIVED -> connect(memberId, otherId);
      case FRIEND -> other;
      case NONE, REQUESTED -> throw new CustomException(ErrorCode.FRIEND_REQUEST_GONE);
    };
  }

  /** 받은 요청을 거절하거나, 보낸 요청을 취소하거나, 친구를 끊는다. 상대에게 알리지 않는다 */
  public void remove(UUID memberId, UUID otherId) {
    friendRepository.lock(memberId, otherId);
    friendRepository.delete(pairId(memberId, otherId));
  }

  /** 요청을 주고받았거나 친구인 학생만 차단한다. 푸는 것은 커뮤니티의 차단 목록에서 한다 */
  public void block(UUID memberId, UUID otherId) {
    if (lockReachable(memberId, otherId, ErrorCode.FRIEND_UNAVAILABLE).relation() == FriendRelation.NONE) {
      throw new CustomException(ErrorCode.FRIEND_UNAVAILABLE);
    }
    moderationService.block(memberId, otherId, AuthorDisplay.FULL);
  }

  // 익명 글에서 한 차단으로 친구가 사라지면 그 글을 친구가 썼다는 것이 드러난다
  @EventListener
  void removeBlocked(MemberBlocked blocked) {
    if (blocked.display() != AuthorDisplay.ANONYMOUS) {
      remove(blocked.memberId(), blocked.blockedMemberId());
    }
  }

  public FriendCodeResponse createCode(UUID memberId) {
    friendCodeRepository.deleteExpired();
    byte[] bytes = new byte[CODE_BYTES];
    random.nextBytes(bytes);
    String code = Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    Instant expiresAt = Instant.now().plus(CODE_LIFETIME);
    friendCodeRepository.create(code, memberId, expiresAt);
    return new FriendCodeResponse(code, "/friends/add?code=" + code, expiresAt);
  }

  /** QR을 찍은 학생에게 누구의 QR인지 보여 준다 */
  @Transactional(readOnly = true)
  public FriendResponse getCodeOwner(UUID memberId, String code) {
    return friendRepository.findReachable(memberId, findCodeOwner(memberId, code))
        .orElseThrow(() -> new CustomException(ErrorCode.FRIEND_CODE_EXPIRED));
  }

  /** QR을 보여 준 것이 동의이므로 바로 친구가 된다 */
  public FriendResponse addByCode(UUID memberId, String code) {
    UUID ownerId = findCodeOwner(memberId, code);
    FriendResponse owner = lockReachable(memberId, ownerId, ErrorCode.FRIEND_CODE_EXPIRED);
    return owner.relation() == FriendRelation.FRIEND ? owner : connect(memberId, ownerId);
  }

  /** 친구와 대화할 채팅방의 id를 준다 */
  public UUID openChat(UUID memberId, UUID friendId) {
    friendRepository.lock(memberId, friendId);
    UUID id = pairId(memberId, friendId);
    if (!friendRepository.isAccepted(id)) {
      throw new CustomException(ErrorCode.FRIEND_ONLY);
    }
    UUID roomId = chatRoomService.openDirect(ChatRoomKind.FRIEND_DIRECT, id, "친구 채팅",
        new ChatEntrant(memberId, AuthorDisplay.FULL), new ChatEntrant(friendId, AuthorDisplay.FULL));
    chatRoomService.recallPeer(roomId, memberId);
    return roomId;
  }

  private FriendResponse connect(UUID memberId, UUID otherId) {
    friendRepository.accept(pairId(memberId, otherId), otherId, memberId);
    sendNotification(otherId, memberId, NotificationKind.FRIEND_ADDED, " 님과 친구가 됐어요");
    return friendRepository.findReachable(memberId, otherId).orElseThrow();
  }

  private FriendResponse lockReachable(UUID memberId, UUID otherId, ErrorCode missing) {
    friendRepository.lock(memberId, otherId);
    return friendRepository.findReachable(memberId, otherId).orElseThrow(() -> new CustomException(missing));
  }

  private UUID findCodeOwner(UUID memberId, String code) {
    UUID ownerId = friendCodeRepository.findOwner(code).orElseThrow(() -> new CustomException(ErrorCode.FRIEND_CODE_EXPIRED));
    if (ownerId.equals(memberId)) {
      throw new CustomException(ErrorCode.OWN_FRIEND_CODE);
    }
    return ownerId;
  }

  // 요청과 취소를 되풀이해도 한 사람의 알림은 하루에 한 번만 간다
  private void sendNotification(UUID receiverId, UUID actorId, NotificationKind kind, String title) {
    Member actor = memberService.getMember(actorId);
    String year = AdmissionYear.of(actor.getStudentId());
    String body = Stream.of(year.isEmpty() ? "" : year + "학번", actor.getMajor() == null ? "" : actor.getMajor())
        .filter(text -> !text.isEmpty()).collect(Collectors.joining(" "));
    eventPublisher.publishEvent(new NotificationRequested(receiverId, kind, kind + ":" + actorId + ":" + LocalDate.now(SEOUL),
        actor.getName() + title, body, "/friends"));
  }

  private List<FriendResponse> filter(List<FriendResponse> requests, FriendRelation relation) {
    return requests.stream().filter(request -> request.relation() == relation).toList();
  }

  // 누가 먼저여도 같은 값이 되게 순서를 맞춘다
  private UUID pairId(UUID first, UUID second) {
    String members = Stream.of(first, second).map(UUID::toString).sorted().collect(Collectors.joining(":"));
    return UUID.nameUUIDFromBytes(members.getBytes(StandardCharsets.UTF_8));
  }
}
