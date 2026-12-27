package com.twinfang.sejongcampus.chat.core;

import java.util.UUID;

/** 참여자마다 하나인 실시간 채널. 방마다 두지 않아서, 나가거나 내보낸 사람은 구독을 끊지 않아도 바로 받지 못한다 */
public final class ChatChannel {

  private static final String PREFIX = "/topic/sejong-campus.chat.";
  private static final String READ_PREFIX = "/topic/sejong-campus.chat-read.";
  private static final String REACTION_PREFIX = "/topic/sejong-campus.chat-reaction.";

  private ChatChannel() {
  }

  public static String of(UUID memberId) {
    return PREFIX + memberId;
  }

  /** 누가 어디까지 읽었는지가 오는 채널. 이미 설치된 앱은 메시지 채널에 메시지만 온다고 보므로 따로 둔다 */
  public static String ofReads(UUID memberId) {
    return READ_PREFIX + memberId;
  }

  /** 메시지의 공감이 바뀐 것이 오는 채널. 읽음과 같은 까닭으로 따로 둔다 */
  public static String ofReactions(UUID memberId) {
    return REACTION_PREFIX + memberId;
  }
}
