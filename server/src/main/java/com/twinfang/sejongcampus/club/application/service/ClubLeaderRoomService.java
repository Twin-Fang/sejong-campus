package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.chat.application.service.ChatMessageService;
import com.twinfang.sejongcampus.chat.application.service.ChatRoomService;
import com.twinfang.sejongcampus.chat.core.ChatLeft;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.club.application.dto.request.ClubLeaderMessageRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubLeaderRoomRequest;
import com.twinfang.sejongcampus.club.application.dto.response.AdminClubLeaderRoomResponse;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubLeaderRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubLeaderRoomRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 세종캠퍼스와 회장단의 채팅방. 들어 있는 사람은 늘 고른 동아리의 지금 회장단이다. 늘 동아리를 먼저 잠그고 방을 나중에 잠근다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubLeaderRoomService {

  private static final ChatRoomKind KIND = ChatRoomKind.CLUB_LEADER_GROUP;

  private final ClubLeaderRepository leaderRepository;
  private final ClubLeaderRoomRepository roomRepository;
  private final ChatRoomService chatRoomService;
  private final ChatMessageService chatMessageService;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public List<AdminClubLeaderRoomResponse> getRooms() {
    return roomRepository.findAll();
  }

  @Transactional(readOnly = true)
  public AdminClubLeaderRoomResponse getRoom(UUID id) {
    return roomRepository.find(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  public AdminClubLeaderRoomResponse create(ClubLeaderRoomRequest request, String adminName) {
    leaderRepository.lock(request.audience().clubIds());
    UUID id = roomRepository.create(request.audience());
    Set<UUID> memberIds = roomRepository.findMemberIds(id);
    if (memberIds.isEmpty()) {
      throw new CustomException(ErrorCode.CLUB_LEADER_EMPTY);
    }
    chatRoomService.openFixed(KIND, id, request.name().strip(), memberIds, "세종캠퍼스에서 채팅방을 열었어요");
    adminActionRepository.insert(adminName, AdminActionType.CLUB_LEADER_ROOM_CREATE, request.name().strip());
    return getRoom(id);
  }

  public void send(UUID id, ClubLeaderMessageRequest request, String adminName) {
    AdminClubLeaderRoomResponse room = getRoom(id);
    if (chatMessageService.sendOfficial(room.chatRoomId(), adminName, request.clientMessageId(), request.content())) {
      adminActionRepository.insert(adminName, AdminActionType.CLUB_LEADER_ROOM_MESSAGE, room.name());
    }
  }

  public void read(UUID id, long seq) {
    roomRepository.read(id, seq);
  }

  public void close(UUID id, String adminName) {
    AdminClubLeaderRoomResponse room = getRoom(id);
    if (!room.closed()) {
      chatRoomService.stop(room.chatRoomId(), "세종캠퍼스에서 채팅방을 닫았어요");
      adminActionRepository.insert(adminName, AdminActionType.CLUB_LEADER_ROOM_CLOSE, room.name());
    }
  }

  /** 동아리를 잠그고 회장단을 바꾼 뒤에 부른다. 새 회장단은 들어오고 그만둔 사람은 나간다 */
  void matchMembers(UUID clubId) {
    roomRepository.findIds(clubId).forEach(id ->
        chatRoomService.matchMembers(getRoom(id).chatRoomId(), () -> roomRepository.findMemberIds(id)));
  }

  /** 회장단인 동안에는 스스로 나갈 수 없다 */
  @EventListener
  void keep(ChatLeft left) {
    if (left.kind() == KIND) {
      throw new CustomException(ErrorCode.CLUB_LEADER_ROOM_KEPT);
    }
  }
}
