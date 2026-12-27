package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatReactionChangeResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatReadResponse;
import com.twinfang.sejongcampus.chat.core.ChatChannel;
import com.twinfang.sejongcampus.chat.core.ChatMember;
import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.chat.infrastructure.config.ChatWebSocketConfig;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.amqp.rabbit.core.RabbitTemplate;
import org.springframework.context.event.EventListener;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.messaging.simp.broker.BrokerAvailabilityEvent;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionalEventListener;

/**
 * 저장한 메시지를 참여자마다의 채널로 보내고 푸시 작업을 큐에 넣는다. 보내기 API를 붙잡지 않게 커밋한 뒤 따로 한다.
 * 여러 스레드가 보내므로 받는 순서는 바뀔 수 있고, 화면은 seq로 줄을 세운다
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class ChatPublisher {

  static final String PUSH_QUEUE = "sejong-campus.chat.push";

  private final ChatMessageService messageService;
  private final ChatReactionService reactionService;
  private final ChatMessageRepository messageRepository;
  private final ChatRoomRepository roomRepository;
  private final ChatActivity chatActivity;
  private final SimpMessagingTemplate messagingTemplate;
  private final RabbitTemplate rabbitTemplate;

  private volatile boolean brokerAvailable;

  public record ChatMessageSaved(UUID messageId) {
  }

  /** 관리자가 숨기거나 다시 보이게 한 메시지 */
  public record ChatMessageChanged(UUID messageId) {
  }

  /** 참여자가 읽은 위치가 앞으로 갔다 */
  public record ChatReadChanged(ChatReadResponse read) {
  }

  /** 메시지의 공감이 바뀌었다. version은 나중에 바뀐 것이 더 크다 */
  public record ChatReactionChanged(UUID roomId, UUID messageId, long version) {
  }

  @EventListener
  void changeAvailability(BrokerAvailabilityEvent event) {
    brokerAvailable = event.isBrokerAvailable();
    log.info("채팅의 실시간 전달을 {}", brokerAvailable ? "시작합니다" : "멈춥니다. RabbitMQ와 연결이 끊겼습니다");
  }

  // RabbitMQ가 끊겨 있으면 실시간 연결도 함께 끊겨 있다. 화면은 다시 연결될 때 afterSeq로 이어 받는다
  @Async(ChatWebSocketConfig.PUBLISH_EXECUTOR)
  @TransactionalEventListener
  void publish(ChatMessageSaved saved) {
    if (!brokerAvailable) {
      return;
    }
    deliver(saved.messageId());
    if (messageRepository.find(saved.messageId()).type() == ChatMessageType.MESSAGE) {
      rabbitTemplate.convertAndSend(PUSH_QUEUE, saved.messageId().toString());
    }
  }

  // 화면은 id가 같은 메시지를 새로 온 것으로 바꾼다. 이 메시지에 한 답장에도 내용이 담겨 있어 함께 보낸다
  @Async(ChatWebSocketConfig.PUBLISH_EXECUTOR)
  @TransactionalEventListener
  void publishChanged(ChatMessageChanged changed) {
    if (brokerAvailable) {
      deliver(changed.messageId());
      messageRepository.findReplies(changed.messageId()).forEach(this::deliver);
    }
  }

  // 큰 방에서 모두가 모두에게 알리지 않게 방을 보고 있는 사람에게만 보낸다. 나머지는 방을 열 때 받는다
  @Async(ChatWebSocketConfig.PUBLISH_EXECUTOR)
  @TransactionalEventListener
  void publishRead(ChatReadChanged changed) {
    if (!brokerAvailable) {
      return;
    }
    ChatReadResponse read = changed.read();
    List<UUID> memberIds = roomRepository.findMembers(read.roomId()).stream().filter(member -> !member.left()).map(ChatMember::memberId).toList();
    chatActivity.findViewers(read.roomId(), memberIds)
        .forEach(memberId -> messagingTemplate.convertAndSend(ChatChannel.ofReads(memberId), read));
  }

  @Async(ChatWebSocketConfig.PUBLISH_EXECUTOR)
  @TransactionalEventListener
  void publishReaction(ChatReactionChanged changed) {
    if (!brokerAvailable) {
      return;
    }
    Map<UUID, ChatReactionChangeResponse> received = reactionService.getReceived(changed);
    chatActivity.findViewers(changed.roomId(), received.keySet())
        .forEach(memberId -> messagingTemplate.convertAndSend(ChatChannel.ofReactions(memberId), received.get(memberId)));
  }

  private void deliver(UUID messageId) {
    messageService.getReceived(messageId).forEach((memberId, message) -> messagingTemplate.convertAndSend(ChatChannel.of(memberId), message));
  }
}
