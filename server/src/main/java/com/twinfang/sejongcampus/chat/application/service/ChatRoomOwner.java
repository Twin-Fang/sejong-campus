package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.chat.core.ChatDomain;
import java.util.Collection;
import java.util.Map;
import java.util.UUID;

/** 방이 딸린 서비스가 채팅 화면에 덧붙이는 말. 채팅은 다른 서비스를 모르므로 서비스마다 하나씩 구현한다 */
public interface ChatRoomOwner {

  ChatDomain domain();

  /** 대상마다의 이름표. 예: 공동구매, 동아리 이름 */
  Map<UUID, String> findLabels(Collection<UUID> targetIds);

  /** 단체 방에서 이름 옆에 표시를 붙일 회원과 그 표시. 예: 글쓴이, 운영진 */
  Map<UUID, String> findBadges(UUID targetId);

  /** 이 회원이 이 대상을 두고 새로 말을 걸 수 있는지. 1:1 방에서 나간 상대를 다시 부를 때 본다 */
  default boolean isOpen(UUID targetId, UUID memberId) {
    return false;
  }
}
