package com.twinfang.sejongcampus.friend.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatRoomOwner;
import com.twinfang.sejongcampus.chat.core.ChatDomain;
import com.twinfang.sejongcampus.friend.infrastructure.repository.FriendRepository;
import java.util.Collection;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 채팅에 두 사람이 지금 친구인지 알려 준다. 방의 대상은 friendship의 id다 */
@Component
@RequiredArgsConstructor
class FriendChatRoomOwner implements ChatRoomOwner {

  private final FriendRepository friendRepository;

  @Override
  public ChatDomain domain() {
    return ChatDomain.FRIEND;
  }

  @Override
  public Map<UUID, String> findLabels(Collection<UUID> targetIds) {
    return Map.of();
  }

  @Override
  public Map<UUID, String> findBadges(UUID targetId) {
    return Map.of();
  }

  @Override
  public boolean isOpen(UUID targetId, UUID memberId) {
    return friendRepository.isAccepted(targetId);
  }
}
