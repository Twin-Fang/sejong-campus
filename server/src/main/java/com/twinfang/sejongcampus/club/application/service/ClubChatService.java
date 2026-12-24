package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatRoomService;
import com.twinfang.sejongcampus.chat.core.ChatEntrant;
import com.twinfang.sejongcampus.chat.core.ChatGroup;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.club.application.dto.response.ClubChatRoomResponse;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubChatRoomRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubChatRoomRepository.ClubChatRoom;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 동아리마다 여러 개인 채팅방. 소속과 방이 엇갈리지 않게 늘 동아리를 먼저 잠그고 방을 나중에 잠근다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubChatService {

  private static final ChatRoomKind KIND = ChatRoomKind.CLUB_GROUP;

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubChatRoomRepository clubChatRoomRepository;
  private final ChatRoomService chatRoomService;

  @Transactional(readOnly = true)
  public List<ClubChatRoomResponse> getRooms(UUID clubId, UUID memberId) {
    clubAccess.requireMember(clubId, memberId);
    List<ClubChatRoom> rooms = clubChatRoomRepository.findAll(clubId);
    Map<UUID, ChatGroup> groups = chatRoomService.findGroups(KIND, rooms.stream().map(ClubChatRoom::id).toList(), memberId);
    return rooms.stream().map(room -> ClubChatRoomResponse.of(room, groups.get(room.id()))).toList();
  }

  /** 만든 운영진은 바로 들어간다. 대화할 채팅방의 id를 준다 */
  public UUID create(UUID clubId, UUID memberId, String name) {
    clubMemberRepository.lock(clubId);
    clubAccess.requireManager(clubId, memberId);
    return enter(clubChatRoomRepository.create(clubId, name), name, memberId);
  }

  public void rename(UUID clubId, UUID id, UUID memberId, String name) {
    findManaged(clubId, id, memberId);
    clubChatRoomRepository.rename(id, name);
    chatRoomService.rename(KIND, id, name);
  }

  /** 모두 내보낸다. 나눈 대화는 지우지 않는다 */
  public void delete(UUID clubId, UUID id, UUID memberId) {
    findManaged(clubId, id, memberId);
    clubChatRoomRepository.delete(id);
    chatRoomService.close(KIND, id);
  }

  /** 이미 들어와 있으면 그대로 두고 대화할 채팅방의 id를 준다. 나가는 것은 채팅의 나가기를 쓴다 */
  public UUID enter(UUID clubId, UUID id, UUID memberId) {
    clubMemberRepository.lock(clubId);
    clubAccess.requireMember(clubId, memberId);
    return enter(id, find(clubId, id).name(), memberId);
  }

  /** 부원에서 빠지거나 운영진을 그만둔 뒤에 부른다. 이제 부원도 운영진도 아니면 이 동아리의 모든 방에서 내보낸다 */
  void removeOutsider(UUID clubId, UUID memberId) {
    if (!clubAccess.isMember(clubId, memberId)) {
      clubChatRoomRepository.findAll(clubId).stream()
          .flatMap(room -> chatRoomService.findRooms(KIND, room.id()).stream())
          .forEach(roomId -> chatRoomService.remove(roomId, memberId));
    }
  }

  // 부원 명단에서 서로 이름을 보므로 방에서도 가리지 않는다
  private UUID enter(UUID id, String name, UUID memberId) {
    return chatRoomService.openGroup(KIND, id, name, new ChatEntrant(memberId, AuthorDisplay.FULL));
  }

  private void findManaged(UUID clubId, UUID id, UUID memberId) {
    clubMemberRepository.lock(clubId);
    clubAccess.requireManager(clubId, memberId);
    find(clubId, id);
  }

  private ClubChatRoom find(UUID clubId, UUID id) {
    return clubChatRoomRepository.find(clubId, id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
