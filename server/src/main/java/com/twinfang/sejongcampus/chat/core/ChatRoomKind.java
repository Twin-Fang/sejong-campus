package com.twinfang.sejongcampus.chat.core;

import java.util.Arrays;
import java.util.List;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 방이 딸린 서비스. 새 서비스는 여기에 한 줄을 더하고 ChatRoomService를 부른다. 이름은 DB에 남으므로 바꾸지 않는다 */
@Getter
@RequiredArgsConstructor
public enum ChatRoomKind {
  MARKET_DIRECT(ChatDomain.MARKET, true),
  MARKET_GROUP(ChatDomain.MARKET, false),
  CLUB_GROUP(ChatDomain.CLUB, false),
  FRIEND_DIRECT(ChatDomain.FRIEND, true);

  private final ChatDomain domain;
  private final boolean direct;

  public static List<ChatRoomKind> of(ChatDomain domain) {
    return Arrays.stream(values()).filter(kind -> kind.domain == domain).toList();
  }
}
