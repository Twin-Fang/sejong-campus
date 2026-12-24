package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.UUID;

/** peer와 peerAvatar는 1:1 방의 상대이고 단체 방이면 null이다. unreadCount는 100까지만 센다 */
public record ChatRoomResponse(UUID id, ChatRoomKind kind, UUID targetId, String title, String peer, Avatar peerAvatar, int memberCount,
    UUID myParticipantId, boolean muted, long lastReadSeq, int unreadCount, ChatMessageResponse lastMessage) {

  public ChatRoomResponse withMessages(int unreadCount, ChatMessageResponse lastMessage) {
    return new ChatRoomResponse(id, kind, targetId, title, peer, peerAvatar, memberCount, myParticipantId, muted, lastReadSeq, unreadCount, lastMessage);
  }
}
