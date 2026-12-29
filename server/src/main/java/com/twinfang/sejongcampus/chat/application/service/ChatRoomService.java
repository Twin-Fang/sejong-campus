package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessageResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatPinResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatReadResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatRoomDetailResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatRoomResponse;
import com.twinfang.sejongcampus.chat.application.service.ChatPublisher.ChatMessageSaved;
import com.twinfang.sejongcampus.chat.application.service.ChatPublisher.ChatReadChanged;
import com.twinfang.sejongcampus.chat.core.ChatDomain;
import com.twinfang.sejongcampus.chat.core.ChatEntrant;
import com.twinfang.sejongcampus.chat.core.ChatGroup;
import com.twinfang.sejongcampus.chat.core.ChatLeft;
import com.twinfang.sejongcampus.chat.core.ChatMember;
import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository.Participant;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository.Peer;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityModerationService;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.function.Supplier;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.Assert;
import org.springframework.util.DigestUtils;

/**
 * 채팅방. 다른 서비스는 openDirect, openGroup, remove, notice, rename, close로 방을 만들고 사람을 넣고 빼고 안내를 남긴다.
 * 서비스의 글을 잠근다면 이 메서드들을 부르기 전에 잠근다. 순서가 엇갈리면 서로 기다리다 멈춘다.
 * 누구와 말할 수 있는지는 부르는 서비스가 확인한다. 회원 id로 방을 여는 API는 두지 않는다
 */
@Service
@RequiredArgsConstructor
@Transactional
public class ChatRoomService {

  private static final int MAX_UNREAD = 100;

  private final ChatRoomRepository roomRepository;
  private final ChatMessageRepository messageRepository;
  private final ChatFiles chatFiles;
  private final ChatReferences chatReferences;
  private final CommunityModerationService moderationService;
  private final NotificationRepository notificationRepository;
  private final ApplicationEventPublisher eventPublisher;
  private final List<ChatRoomOwner> owners;

  /** 이 대상을 두고 두 사람이 말하는 방을 열거나 찾는다. 나갔던 opener는 다시 들어오고, 나간 peer는 그대로 둔다(recallPeer) */
  public UUID openDirect(ChatRoomKind kind, UUID targetId, String title, ChatEntrant opener, ChatEntrant peer) {
    Assert.isTrue(kind.isDirect(), "1:1 방의 종류가 아닙니다");
    Assert.isTrue(!opener.memberId().equals(peer.memberId()), "자기 자신과는 방을 열 수 없습니다");
    UUID roomId = roomRepository.findOrCreate(kind, targetId, directKey(opener.memberId(), peer.memberId()), title);
    roomRepository.lock(roomId);
    if (roomRepository.findParticipant(roomId, opener.memberId()).isEmpty()) {
      roomRepository.enter(roomId, opener);
    }
    roomRepository.enterFirstTime(roomId, peer);
    return roomId;
  }

  /** 나간 상대에게 다시 말을 걸 수 있게 한다. 상대는 다음 메시지가 올 때 들어온다. 차단한 사이면 그대로 둔다 */
  public void recallPeer(UUID roomId, UUID memberId) {
    UUID participantId = requireParticipant(roomId, memberId).id();
    roomRepository.findPeer(participantId).filter(peer -> peer.left() && !peer.blocked())
        .ifPresent(peer -> roomRepository.recall(peer.id()));
  }

  /** 이 대상의 단체 방에 넣는다. 방이 없으면 만들고, 이미 들어와 있으면 그대로 둔다 */
  public UUID openGroup(ChatRoomKind kind, UUID targetId, String title, ChatEntrant entrant) {
    Assert.isTrue(!kind.isDirect(), "단체 방의 종류가 아닙니다");
    UUID roomId = roomRepository.findOrCreate(kind, targetId, "", title);
    roomRepository.lock(roomId);
    if (roomRepository.findParticipant(roomId, entrant.memberId()).isPresent()) {
      return roomId;
    }
    enterGroup(kind, roomId, entrant);
    return roomId;
  }

  /** 들어올 사람을 서비스가 정하는 단체 방을 연다. 한 사람씩 들어왔다고 알리지 않고 notice 하나만 남긴다 */
  public UUID openFixed(ChatRoomKind kind, UUID targetId, String title, Set<UUID> memberIds, String notice) {
    UUID roomId = roomRepository.findOrCreate(kind, targetId, "", title);
    memberIds.forEach(memberId -> roomRepository.enter(roomId, new ChatEntrant(memberId, AuthorDisplay.FULL)));
    notice(roomId, notice);
    return roomId;
  }

  /** 세종캠퍼스가 이 회원에게 말하는 방을 열거나 찾는다. 나갔으면 다시 들어오고, 들어왔다고 알리지 않는다 */
  public UUID openWith(ChatRoomKind kind, UUID targetId, String title, UUID memberId) {
    UUID roomId = roomRepository.findOrCreate(kind, targetId, "", title);
    roomRepository.lock(roomId);
    if (roomRepository.findParticipant(roomId, memberId).isEmpty()) {
      roomRepository.enter(roomId, new ChatEntrant(memberId, AuthorDisplay.FULL));
    }
    return roomId;
  }

  /** openFixed로 연 방에 있는 사람을 맞춘다. 다른 변경과 엇갈리지 않게 memberIds는 방을 잠근 뒤에 읽는다. 닫은 방에서는 내보내기만 한다 */
  public void matchMembers(UUID roomId, Supplier<Set<UUID>> memberIds) {
    roomRepository.lock(roomId);
    Set<UUID> expected = memberIds.get();
    Set<UUID> present = roomRepository.findMembers(roomId).stream().filter(member -> !member.left()).map(ChatMember::memberId)
        .collect(Collectors.toSet());
    present.stream().filter(memberId -> !expected.contains(memberId)).forEach(memberId -> remove(roomId, memberId));
    if (!roomRepository.isClosed(roomId)) {
      expected.stream().filter(memberId -> !present.contains(memberId)).forEach(memberId ->
          append(roomId, roomRepository.enter(roomId, new ChatEntrant(memberId, AuthorDisplay.FULL)), ChatMessageType.JOINED, ""));
    }
  }

  /** 방에 있는 사람은 그대로 두고 더 보낼 수 없게 한다. 지난 대화는 볼 수 있다 */
  public void stop(UUID roomId, String notice) {
    notice(roomId, notice);
    roomRepository.close(roomId);
  }

  /** 방에 있는 사람이 다른 회원을 부른다. 이미 있으면 false다. 스스로 나간 사람은 다시 불러들이지 않는다 */
  public boolean invite(ChatRoomKind kind, UUID roomId, ChatEntrant entrant) {
    roomRepository.lock(roomId);
    Optional<ChatMember> member = roomRepository.findMembers(roomId).stream()
        .filter(found -> found.memberId().equals(entrant.memberId())).findFirst();
    if (member.isPresent()) {
      if (member.get().left()) {
        throw new CustomException(ErrorCode.CHAT_MEMBER_LEFT);
      }
      return false;
    }
    enterGroup(kind, roomId, entrant);
    return true;
  }

  /** 방에 들어온 적이 있는 회원 */
  @Transactional(readOnly = true)
  public List<ChatMember> findMembers(UUID roomId) {
    return roomRepository.findMembers(roomId);
  }

  /** 이 대상을 두고 한 번이라도 말이 오간 방. 1:1 방은 여러 개일 수 있다 */
  @Transactional(readOnly = true)
  public List<UUID> findRooms(ChatRoomKind kind, UUID targetId) {
    return roomRepository.findRoomIds(kind, targetId);
  }

  /** 대상마다의 단체 방에 몇 명이 있고 이 회원이 들어와 있는지. 방을 연 적이 없는 대상은 빠진다 */
  @Transactional(readOnly = true)
  public Map<UUID, ChatGroup> findGroups(ChatRoomKind kind, List<UUID> targetIds, UUID memberId) {
    return targetIds.isEmpty() ? Map.of() : roomRepository.findGroups(kind, targetIds, memberId).stream()
        .collect(Collectors.toMap(ChatGroup::targetId, Function.identity()));
  }

  /** 장터 글의 종류나 동아리 이름. 글을 지웠으면 null이다 */
  @Transactional(readOnly = true)
  public String findLabel(ChatRoomKind kind, UUID targetId) {
    return owner(kind.getDomain()).findLabels(List.of(targetId)).get(targetId);
  }

  @Transactional(readOnly = true)
  public boolean isOpen(ChatRoomKind kind, UUID targetId, UUID memberId) {
    return owner(kind.getDomain()).isOpen(targetId, memberId);
  }

  /** 두 사람의 1:1 방. 연 적이 없으면 비어 있다 */
  @Transactional(readOnly = true)
  public Optional<UUID> findDirect(ChatRoomKind kind, UUID targetId, UUID first, UUID second) {
    return roomRepository.findRoomId(kind, targetId, directKey(first, second));
  }

  /** 다른 서비스가 내보낼 때 부른다. 이미 방에 없으면 그대로 둔다 */
  public void remove(UUID roomId, UUID memberId) {
    roomRepository.lock(roomId);
    roomRepository.findParticipant(roomId, memberId).ifPresent(participant -> {
      roomRepository.leave(participant.id());
      append(roomId, participant.id(), ChatMessageType.LEFT, "");
    });
  }

  public void rename(ChatRoomKind kind, UUID targetId, String title) {
    findRooms(kind, targetId).forEach(roomId -> roomRepository.rename(roomId, title));
  }

  /** 이 대상의 방에서 모두 내보낸다. 신고와 대화를 확인할 수 있게 방과 메시지는 남긴다 */
  public void close(ChatRoomKind kind, UUID targetId) {
    findRooms(kind, targetId).forEach(roomId -> {
      roomRepository.lock(roomId);
      roomRepository.leaveAll(roomId);
    });
  }

  /** 회원이 스스로 나갈 때 부른다. 방이 딸린 서비스가 함께 처리하게 알리고, 그쪽이 실패하면 나가지 않은 것이 된다 */
  public void leave(UUID roomId, UUID memberId) {
    roomRepository.findParticipant(roomId, memberId).ifPresent(participant -> {
      eventPublisher.publishEvent(new ChatLeft(participant.kind(), participant.targetId(), memberId));
      remove(roomId, memberId);
    });
  }

  /** 다른 서비스가 방에 남기는 안내. 예: 판매자가 예약 중으로 바꿨어요. 안 읽은 수에 넣지 않고 푸시하지 않는다 */
  public void notice(UUID roomId, String content) {
    if (!roomRepository.lock(roomId)) {
      throw notFound();
    }
    append(roomId, null, ChatMessageType.NOTICE, content);
  }

  /** domain이 null이면 모든 서비스의 방을 준다 */
  @Transactional(readOnly = true)
  public Page<ChatRoomResponse> getRooms(UUID memberId, ChatDomain domain, int page, int size) {
    Page<ChatRoomResponse> rooms = roomRepository.findRooms(memberId, domain, PageRequest.of(page, size));
    List<UUID> roomIds = rooms.map(ChatRoomResponse::id).toList();
    Map<UUID, Integer> unread = messageRepository.countUnread(memberId, roomIds, MAX_UNREAD);
    Map<UUID, ChatMessageResponse> last = findLast(memberId, roomIds);
    Map<UUID, String> labels = findLabels(rooms.getContent());
    return rooms.map(room -> room.with(labels.get(room.targetId()), unread.getOrDefault(room.id(), 0), last.get(room.id())));
  }

  @Transactional(readOnly = true)
  public int countUnread(UUID memberId) {
    return messageRepository.countUnread(memberId, roomRepository.findUnreadRoomIds(memberId), MAX_UNREAD).values().stream()
        .mapToInt(Integer::intValue).sum();
  }

  @Transactional(readOnly = true)
  public ChatRoomDetailResponse getRoom(UUID roomId, UUID memberId) {
    ChatRoomResponse room = roomRepository.findRoom(roomId, memberId).orElseThrow(this::notFound);
    List<UUID> roomIds = List.of(roomId);
    boolean open = room.kind().isDirect() && isOpen(room.kind(), room.targetId(), memberId);
    Map<UUID, String> badges = room.kind().isDirect() ? Map.of() : owner(room.kind().getDomain()).findBadges(room.targetId());
    return new ChatRoomDetailResponse(room.with(findLabel(room.kind(), room.targetId()),
        messageRepository.countUnread(memberId, roomIds, MAX_UNREAD).getOrDefault(roomId, 0),
        findLast(memberId, roomIds).get(roomId)), roomRepository.findParticipants(roomId, memberId, open, badges), findPin(roomId, memberId));
  }

  public void read(UUID roomId, UUID memberId, long seq) {
    UUID participantId = requireParticipant(roomId, memberId).id();
    roomRepository.read(participantId, seq)
        .ifPresent(read -> eventPublisher.publishEvent(new ChatReadChanged(new ChatReadResponse(roomId, participantId, read))));
    notificationRepository.readByPath(memberId, ChatPushNotifier.path(roomId));
  }

  public void changeMuted(UUID roomId, UUID memberId, boolean muted) {
    roomRepository.updateMuted(requireParticipant(roomId, memberId).id(), muted);
  }

  /** 커뮤니티의 차단에 더한다. 푸는 것도 커뮤니티의 차단 목록에서 한다 */
  public void block(UUID roomId, UUID memberId, UUID participantId) {
    if (requireParticipant(roomId, memberId).id().equals(participantId)) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    ChatEntrant blocked = roomRepository.findEntrant(roomId, participantId).orElseThrow(this::notFound);
    moderationService.block(memberId, blocked.memberId(), blocked.display());
  }

  /** 방에 없는 사람에게는 방이 있는지도 알리지 않는다 */
  @Transactional(readOnly = true)
  public Participant requireParticipant(UUID roomId, UUID memberId) {
    return roomRepository.findParticipant(roomId, memberId).orElseThrow(this::notFound);
  }

  /** 1:1 방에서 상대에게 말할 수 있는지. peer는 방에 남아 있거나 다시 부를 수 있는 상대이고, 없으면 나간 것으로 본다 */
  @Transactional(readOnly = true)
  public Peer requireSendable(Participant sender, UUID memberId, Optional<Peer> peer) {
    Peer found = peer.orElseThrow(() -> new CustomException(ErrorCode.CHAT_PEER_LEFT));
    if (found.blocked()) {
      throw new CustomException(ErrorCode.CHAT_BLOCKED);
    }
    if (sender.kind() == ChatRoomKind.FRIEND_DIRECT && !isOpen(sender.kind(), sender.targetId(), memberId)) {
      throw new CustomException(ErrorCode.FRIEND_ONLY);
    }
    return found;
  }

  private void enterGroup(ChatRoomKind kind, UUID roomId, ChatEntrant entrant) {
    if (roomRepository.countParticipants(roomId) >= kind.getMaxParticipants()) {
      throw new CustomException(ErrorCode.CHAT_ROOM_FULL,
          "대화방에 " + kind.getMaxParticipants() + "명이 모두 들어왔어요. 자리가 나면 들어올 수 있어요.");
    }
    append(roomId, roomRepository.enter(roomId, entrant), ChatMessageType.JOINED, "");
  }

  private Map<UUID, ChatMessageResponse> findLast(UUID memberId, List<UUID> roomIds) {
    return chatReferences.fill(chatFiles.fill(messageRepository.findLast(memberId, roomIds)), memberId).stream()
        .collect(Collectors.toMap(ChatMessageResponse::roomId, Function.identity()));
  }

  private ChatPinResponse findPin(UUID roomId, UUID memberId) {
    return messageRepository.findPin(roomId, memberId)
        .map(pin -> pin.withMessage(chatReferences.fill(chatFiles.fill(List.of(pin.message())), memberId).getFirst()))
        .orElse(null);
  }

  private Map<UUID, String> findLabels(List<ChatRoomResponse> rooms) {
    Map<ChatDomain, List<UUID>> targetIds = rooms.stream()
        .collect(Collectors.groupingBy(room -> room.kind().getDomain(), Collectors.mapping(ChatRoomResponse::targetId, Collectors.toList())));
    return targetIds.entrySet().stream()
        .flatMap(entry -> owner(entry.getKey()).findLabels(entry.getValue()).entrySet().stream())
        .collect(Collectors.toMap(Map.Entry::getKey, Map.Entry::getValue, (first, same) -> first));
  }

  private ChatRoomOwner owner(ChatDomain domain) {
    return owners.stream().filter(owner -> owner.domain() == domain).findFirst().orElseThrow();
  }

  private void append(UUID roomId, UUID participantId, ChatMessageType type, String content) {
    eventPublisher.publishEvent(new ChatMessageSaved(messageRepository.append(roomId, participantId, type, content, null)));
  }

  // 누가 먼저 열어도 같은 값이 되게 순서를 맞춘다
  private String directKey(UUID first, UUID second) {
    String members = Stream.of(first, second).map(UUID::toString).sorted().collect(Collectors.joining(":"));
    return DigestUtils.md5DigestAsHex(members.getBytes(StandardCharsets.UTF_8));
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
