package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatRoomOwner;
import com.twinfang.sejongcampus.chat.core.ChatDomain;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubChatRoomRepository;
import java.util.Collection;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 채팅에 동아리 이름과 운영진을 알려 준다 */
@Component
@RequiredArgsConstructor
class ClubChatRoomOwner implements ChatRoomOwner {

  private final ClubChatRoomRepository chatRoomRepository;

  @Override
  public ChatDomain domain() {
    return ChatDomain.CLUB;
  }

  @Override
  public Map<UUID, String> findLabels(Collection<UUID> targetIds) {
    return chatRoomRepository.findClubNames(targetIds);
  }

  @Override
  public Map<UUID, String> findBadges(UUID targetId) {
    return chatRoomRepository.findManagerIds(targetId).stream().collect(Collectors.toMap(Function.identity(), id -> "운영진"));
  }
}
