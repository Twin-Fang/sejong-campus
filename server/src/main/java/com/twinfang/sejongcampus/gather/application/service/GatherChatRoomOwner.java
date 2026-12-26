package com.twinfang.sejongcampus.gather.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatRoomOwner;
import com.twinfang.sejongcampus.chat.core.ChatDomain;
import com.twinfang.sejongcampus.gather.infrastructure.repository.GatherRepository;
import java.util.Collection;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 채팅에 글의 종류와 글쓴이를 알려 준다. 지운 글이면 비어 있다 */
@Component
@RequiredArgsConstructor
class GatherChatRoomOwner implements ChatRoomOwner {

  private final GatherRepository gatherRepository;

  @Override
  public ChatDomain domain() {
    return ChatDomain.GATHER;
  }

  @Override
  public Map<UUID, String> findLabels(Collection<UUID> targetIds) {
    return gatherRepository.findTypes(targetIds).entrySet().stream()
        .collect(Collectors.toMap(Map.Entry::getKey, entry -> entry.getValue().getLabel()));
  }

  @Override
  public Map<UUID, String> findBadges(UUID targetId) {
    return gatherRepository.findAuthorId(targetId).map(authorId -> Map.of(authorId, "글쓴이")).orElse(Map.of());
  }
}
