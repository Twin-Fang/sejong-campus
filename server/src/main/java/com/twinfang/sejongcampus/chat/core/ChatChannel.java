package com.twinfang.sejongcampus.chat.core;

import java.util.UUID;

/** 참여자마다 하나인 실시간 채널. 방마다 두지 않아서, 나가거나 내보낸 사람은 구독을 끊지 않아도 바로 받지 못한다 */
public final class ChatChannel {

  private static final String PREFIX = "/topic/sejong-campus.chat.";

  private ChatChannel() {
  }

  public static String of(UUID memberId) {
    return PREFIX + memberId;
  }
}
