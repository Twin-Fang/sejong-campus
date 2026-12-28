package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.List;
import java.util.UUID;

/**
 * peer와 peerAvatar는 1:1 방의 상대이고 단체 방이면 null이다. peerMemberId는 프로필을 열 회원 id이고, 상대가 이름을 모두 보일 때만 준다. avatars는 단체 방에 있는 다른 사람 두 명까지이고, photoUrls는 차례가 같은 그 사람의 사진이며 없으면 null이다.
 * label은 장터 글의 종류나 동아리 이름이고 글을 지웠으면 null이다. unreadCount는 100까지만 센다.
 * closed면 더 보낼 수 없고 지난 대화는 볼 수 있다
 */
public record ChatRoomResponse(UUID id, ChatRoomKind kind, UUID targetId, String title, String peer, Avatar peerAvatar, String peerPhotoUrl, UUID peerMemberId,
    List<Avatar> avatars, List<String> photoUrls, String label, int memberCount,
    UUID myParticipantId, boolean muted, long lastReadSeq, int unreadCount, ChatMessageResponse lastMessage, boolean closed) {

  public ChatRoomResponse with(String label, int unreadCount, ChatMessageResponse lastMessage) {
    return new ChatRoomResponse(id, kind, targetId, title, peer, peerAvatar, peerPhotoUrl, peerMemberId, avatars, photoUrls, label, memberCount, myParticipantId, muted,
        lastReadSeq, unreadCount, lastMessage, closed);
  }
}
