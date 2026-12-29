package com.twinfang.sejongcampus.support.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatRoomOwner;
import com.twinfang.sejongcampus.chat.core.ChatDomain;
import java.util.Collection;
import java.util.Map;
import java.util.UUID;
import org.springframework.stereotype.Component;

/** 방 이름이 세종캠퍼스라 채팅에 덧붙일 말이 없다 */
@Component
class SupportChatRoomOwner implements ChatRoomOwner {

  @Override
  public ChatDomain domain() {
    return ChatDomain.SUPPORT;
  }

  @Override
  public Map<UUID, String> findLabels(Collection<UUID> targetIds) {
    return Map.of();
  }

  @Override
  public Map<UUID, String> findBadges(UUID targetId) {
    return Map.of();
  }
}
