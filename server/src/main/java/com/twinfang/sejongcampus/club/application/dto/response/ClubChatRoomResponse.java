package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatGroup;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubChatRoomRepository.ClubChatRoom;
import java.util.UUID;

/** 동아리의 채팅방. chatRoomId는 대화할 방이고, 내가 들어가 있지 않으면 null이다 */
public record ClubChatRoomResponse(UUID id, String name, int memberCount, UUID chatRoomId) {

  public static ClubChatRoomResponse of(ClubChatRoom room, ChatGroup group) {
    return new ClubChatRoomResponse(room.id(), room.name(), group.memberCount(), group.joined() ? group.roomId() : null);
  }
}
