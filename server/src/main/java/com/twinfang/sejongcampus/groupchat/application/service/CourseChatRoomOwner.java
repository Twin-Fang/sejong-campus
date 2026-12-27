package com.twinfang.sejongcampus.groupchat.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatRoomOwner;
import com.twinfang.sejongcampus.chat.core.ChatDomain;
import com.twinfang.sejongcampus.groupchat.infrastructure.repository.CourseChatRoomRepository;
import java.util.Collection;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 채팅에 분반을 알려 준다 */
@Component
@RequiredArgsConstructor
class CourseChatRoomOwner implements ChatRoomOwner {

  private final CourseChatRoomRepository courseChatRoomRepository;

  @Override
  public ChatDomain domain() {
    return ChatDomain.COURSE;
  }

  @Override
  public Map<UUID, String> findLabels(Collection<UUID> targetIds) {
    return courseChatRoomRepository.findSections(targetIds).entrySet().stream()
        .collect(Collectors.toMap(Map.Entry::getKey, entry -> entry.getValue() + "분반"));
  }

  @Override
  public Map<UUID, String> findBadges(UUID targetId) {
    return Map.of();
  }
}
