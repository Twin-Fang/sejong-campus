package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatStoryResponse;
import java.util.Collection;
import java.util.Map;
import java.util.UUID;

/** 스토리가 있는 서비스가 구현한다. 채팅은 그 서비스를 직접 부르지 않는다 */
public interface ChatStorySource {

  /** 이 회원이 지금 볼 수 있는 스토리만 준다 */
  Map<UUID, ChatStoryResponse> findVisible(Collection<UUID> storyIds, UUID viewerId);
}
