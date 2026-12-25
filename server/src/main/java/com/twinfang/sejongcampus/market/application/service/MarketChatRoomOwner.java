package com.twinfang.sejongcampus.market.application.service;

import com.twinfang.sejongcampus.chat.application.service.ChatRoomOwner;
import com.twinfang.sejongcampus.chat.core.ChatDomain;
import com.twinfang.sejongcampus.market.infrastructure.repository.MarketItemRepository;
import java.util.Collection;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 채팅에 글의 종류와 글쓴이를 알려 준다. 지운 글이면 비어 있다 */
@Component
@RequiredArgsConstructor
class MarketChatRoomOwner implements ChatRoomOwner {

  private final MarketItemRepository marketItemRepository;

  @Override
  public ChatDomain domain() {
    return ChatDomain.MARKET;
  }

  @Override
  public Map<UUID, String> findLabels(Collection<UUID> targetIds) {
    return marketItemRepository.findTypes(targetIds).entrySet().stream()
        .collect(Collectors.toMap(Map.Entry::getKey, entry -> switch (entry.getValue()) {
          case USED_GOODS -> "중고거래";
          case GROUP_BUY -> "공동구매";
          case MEAL -> "같이 먹기";
          case ERRAND -> "심부름";
        }));
  }

  @Override
  public Map<UUID, String> findBadges(UUID targetId) {
    return marketItemRepository.findAuthorId(targetId).map(authorId -> Map.of(authorId, "글쓴이")).orElse(Map.of());
  }

  @Override
  public boolean isOpen(UUID targetId, UUID memberId) {
    return marketItemRepository.findItem(targetId, memberId).filter(detail -> !detail.item().closed()).isPresent();
  }
}
