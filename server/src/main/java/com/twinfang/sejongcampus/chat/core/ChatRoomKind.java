package com.twinfang.sejongcampus.chat.core;

import java.util.Arrays;
import java.util.List;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 방이 딸린 서비스. 새 서비스는 여기에 한 줄을 더하고 ChatRoomService를 부른다. 이름은 DB에 남으므로 바꾸지 않는다 */
@Getter
@RequiredArgsConstructor
public enum ChatRoomKind {
  MARKET_DIRECT(ChatDomain.MARKET, true, 2),
  MARKET_GROUP(ChatDomain.MARKET, false, 300),
  CLUB_GROUP(ChatDomain.CLUB, false, 300),
  /** 세종캠퍼스와 동아리 회장단. 들어 있는 사람을 서버가 정해서 수를 막지 않는다 */
  CLUB_LEADER_GROUP(ChatDomain.CLUB, false, Integer.MAX_VALUE),
  FRIEND_DIRECT(ChatDomain.FRIEND, true, 2),
  COURSE_GROUP(ChatDomain.COURSE, false, 300),
  TEAM_GROUP(ChatDomain.TEAM, false, 50),
  /** 같이 하기의 글마다 하나인 방 */
  GATHER_GROUP(ChatDomain.GATHER, false, 300),
  /** 세종캠퍼스와 학생 한 명. 참여자는 학생뿐이고 세종캠퍼스는 방 이름으로만 있어 단체 방으로 둔다 */
  SUPPORT_GROUP(ChatDomain.SUPPORT, false, 1);

  private final ChatDomain domain;
  private final boolean direct;
  private final int maxParticipants;

  /** domain이 null이면 모두다 */
  public static List<ChatRoomKind> of(ChatDomain domain) {
    return Arrays.stream(values()).filter(kind -> domain == null || kind.domain == domain).toList();
  }
}
