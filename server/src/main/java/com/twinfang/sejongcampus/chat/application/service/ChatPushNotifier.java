package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessageResponse;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatMessageRepository.Receiver;
import com.twinfang.sejongcampus.chat.infrastructure.repository.ChatRoomRepository;
import com.twinfang.sejongcampus.notification.application.service.NotificationSender;
import com.twinfang.sejongcampus.notification.application.service.NotificationSettingService;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.amqp.rabbit.annotation.Queue;
import org.springframework.amqp.rabbit.annotation.RabbitListener;
import org.springframework.amqp.rabbit.listener.RabbitListenerEndpointRegistry;
import org.springframework.context.event.EventListener;
import org.springframework.messaging.simp.broker.BrokerAvailabilityEvent;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
public class ChatPushNotifier {

  private static final String LISTENER_ID = "chat-push";

  private final ChatMessageRepository messageRepository;
  private final ChatRoomRepository roomRepository;
  private final ChatActivity chatActivity;
  private final NotificationSettingService notificationSettingService;
  private final NotificationSender notificationSender;
  private final RabbitListenerEndpointRegistry listenerRegistry;

  public static String path(UUID roomId) {
    return "/chat/" + roomId;
  }

  // 처음부터 켜면 RabbitMQ 설정이 없는 서버에서 5초마다 오류를 남긴다. 한 번 켠 뒤에는 끊겨도 스스로 다시 연결한다
  @Async
  @EventListener
  void startListening(BrokerAvailabilityEvent event) {
    if (event.isBrokerAvailable()) {
      listenerRegistry.getListenerContainer(LISTENER_ID).start();
    }
  }

  /** 방을 보고 있거나, 방 알림이나 채팅 알림을 끈 사람에게는 보내지 않는다. 알림은 방마다 하나로 묶고 메시지 내용은 남기지 않는다 */
  @RabbitListener(id = LISTENER_ID, autoStartup = "false", queuesToDeclare = @Queue(ChatPublisher.PUSH_QUEUE))
  void push(String messageId) {
    UUID id = UUID.fromString(messageId);
    List<UUID> candidates = messageRepository.findReceivers(id).stream().filter(Receiver::pushable).map(Receiver::memberId).toList();
    if (candidates.isEmpty()) {
      return;
    }
    ChatMessageResponse message = messageRepository.find(id);
    Set<UUID> viewers = chatActivity.findViewers(message.roomId(), candidates);
    Map<UUID, NotificationSetting> settings = notificationSettingService.findAll(candidates);
    List<UUID> receivers = candidates.stream()
        .filter(memberId -> !viewers.contains(memberId) && settings.get(memberId).isOn(NotificationKind.CHAT_MESSAGE))
        .toList();
    notificationSender.sendMerged(receivers, NotificationMessage.of(NotificationDomain.CHAT, "CHAT:" + message.roomId(),
        message.sender() + (message.official() ? "에서 메시지를 보냈어요" : message.emoticon() != null ? " 님이 이모티콘을 보냈어요" : " 님이 메시지를 보냈어요"), roomRepository.findTitle(message.roomId()), path(message.roomId())));
  }
}
