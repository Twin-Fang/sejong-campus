package com.twinfang.sejongcampus.chat.infrastructure.config;

import com.twinfang.sejongcampus.chat.core.ChatChannel;
import com.twinfang.sejongcampus.member.application.service.PresenceRecorder;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.messaging.Message;
import org.springframework.messaging.MessageChannel;
import org.springframework.messaging.MessageDeliveryException;
import org.springframework.messaging.simp.stomp.StompCommand;
import org.springframework.messaging.simp.stomp.StompHeaderAccessor;
import org.springframework.messaging.support.ChannelInterceptor;
import org.springframework.messaging.support.MessageHeaderAccessor;

/** 클라이언트의 STOMP 명령은 거의 그대로 RabbitMQ로 가므로, 연결과 자기 채널의 구독만 통과시킨다. 거절하면 연결이 끊긴다 */
@RequiredArgsConstructor
class ChatChannelInterceptor implements ChannelInterceptor {

  private static final Set<String> SUBSCRIPTION_HEADERS = Set.of("id", "destination");
  private static final String QUEUE_NAME_HEADER = "x-queue-name";

  private final PresenceRecorder presenceRecorder;

  @Override
  public Message<?> preSend(Message<?> message, MessageChannel channel) {
    StompHeaderAccessor accessor = MessageHeaderAccessor.getAccessor(message, StompHeaderAccessor.class);
    if (accessor == null) {
      throw new MessageDeliveryException(message, "STOMP 메시지가 아닙니다");
    }
    StompCommand command = accessor.getCommand();
    if (command == null) {
      // 연결을 유지하는 신호다. 다른 요청 없이 채팅만 보는 학생도 접속 중으로 남긴다
      if (accessor.getUser() != null) {
        presenceRecorder.record(UUID.fromString(accessor.getUser().getName()));
      }
      return message;
    }
    switch (command) {
      case CONNECT, STOMP, DISCONNECT -> {
      }
      case SUBSCRIBE -> {
        requireOwnChannel(message, accessor);
        removeQueueOptions(accessor);
        accessor.setNativeHeader(QUEUE_NAME_HEADER, "sejong-campus.chat." + UUID.randomUUID());
      }
      case UNSUBSCRIBE -> removeQueueOptions(accessor);
      default -> throw new MessageDeliveryException(message, "쓸 수 없는 명령입니다: " + command);
    }
    return message;
  }

  private void requireOwnChannel(Message<?> message, StompHeaderAccessor accessor) {
    UUID memberId = accessor.getUser() == null ? null : UUID.fromString(accessor.getUser().getName());
    if (memberId == null || !Set.of(ChatChannel.of(memberId), ChatChannel.ofReads(memberId), ChatChannel.ofReactions(memberId))
        .contains(String.valueOf(accessor.getDestination()))) {
      throw new MessageDeliveryException(message, "자기 채널만 구독할 수 있습니다");
    }
  }

  // RabbitMQ는 x-queue-name, durable 같은 머리글로 다른 큐를 받거나 지울 수 있게 한다
  private void removeQueueOptions(StompHeaderAccessor accessor) {
    List.copyOf(accessor.toNativeHeaderMap().keySet()).stream()
        .filter(name -> !SUBSCRIPTION_HEADERS.contains(name))
        .forEach(accessor::removeNativeHeader);
  }
}
