package com.twinfang.sejongcampus.groupchat.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatRoomOwner;
import com.twinfang.sejongcampus.chat.core.ChatDomain;
import com.twinfang.sejongcampus.groupchat.infrastructure.repository.TeamChatRoomRepository;
import java.util.Collection;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 채팅에 팀 채팅방의 방장을 알려 준다 */
@Component
@RequiredArgsConstructor
class TeamChatRoomOwner implements ChatRoomOwner {

  private final TeamChatRoomRepository teamChatRoomRepository;

  @Override
  public ChatDomain domain() {
    return ChatDomain.TEAM;
  }

  @Override
  public Map<UUID, String> findLabels(Collection<UUID> targetIds) {
    return Map.of();
  }

  @Override
  public Map<UUID, String> findBadges(UUID targetId) {
    return teamChatRoomRepository.findLeaderId(targetId).stream().collect(Collectors.toMap(id -> id, id -> "방장"));
  }
}
