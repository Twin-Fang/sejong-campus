package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatRoomOwner;
import com.twinfang.sejongcampus.chat.core.ChatDomain;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubChatRoomRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubLeaderRoomRepository;
import java.util.Collection;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 채팅에 동아리 이름과 운영진을 알려 준다. 세종캠퍼스와 회장단의 방에서는 어느 동아리의 회장단인지 알려 준다 */
@Component
@RequiredArgsConstructor
class ClubChatRoomOwner implements ChatRoomOwner {

  private final ClubChatRoomRepository chatRoomRepository;
  private final ClubLeaderRoomRepository leaderRoomRepository;

  @Override
  public ChatDomain domain() {
    return ChatDomain.CLUB;
  }

  @Override
  public Map<UUID, String> findLabels(Collection<UUID> targetIds) {
    Map<UUID, String> labels = new HashMap<>(chatRoomRepository.findClubNames(targetIds));
    leaderRoomRepository.findExisting(targetIds).forEach(id -> labels.put(id, "세종캠퍼스"));
    return labels;
  }

  @Override
  public Map<UUID, String> findBadges(UUID targetId) {
    Map<UUID, String> positions = leaderRoomRepository.findPositions(targetId);
    return !positions.isEmpty() ? positions : chatRoomRepository.findManagerIds(targetId).stream().collect(Collectors.toMap(Function.identity(), id -> "운영진"));
  }
}
