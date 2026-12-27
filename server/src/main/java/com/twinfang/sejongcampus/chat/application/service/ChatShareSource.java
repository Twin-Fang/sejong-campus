package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatShareResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatShareResponse;
import com.twinfang.sejongcampus.chat.core.ChatShareType;
import java.util.Collection;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

/** 채팅으로 보낼 것이 있는 서비스가 구현한다. 채팅은 그 서비스를 직접 부르지 않는다 */
public interface ChatShareSource {

  /** 이 회원이 지금 볼 수 있는 것만 준다 */
  Map<UUID, ChatShareResponse> findVisible(ChatShareType type, Collection<UUID> ids, UUID viewerId);

  /** 이 가운데 지금 볼 수 있는 회원 */
  Set<UUID> findViewers(ChatShareType type, UUID id, Collection<UUID> memberIds);

  /** 관리자에게 보일 것. 숨겼거나 지웠거나 시간이 지난 것도 준다 */
  Map<UUID, AdminChatShareResponse> findForAdmin(ChatShareType type, Collection<UUID> ids);
}
