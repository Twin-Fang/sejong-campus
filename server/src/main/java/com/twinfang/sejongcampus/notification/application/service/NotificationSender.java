package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.notification.application.dto.response.DeviceDeliveryResponse;
import com.twinfang.sejongcampus.notification.application.service.PushService.PushResult;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.core.PushStatus;
import com.twinfang.sejongcampus.notification.infrastructure.client.PushClient.Outcome;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository.Outgoing;
import java.util.Collection;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * 모든 알림이 지나는 곳. 알림함에 먼저 남기고 기기가 있으면 푸시를 보내며, 실패하면 NotificationRetrier가 다시 보낸다.
 * 받을 학생이 이 종류를 켰는지는 부르는 쪽이 확인한다. FCM을 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션을 걸지 않는다
 */
@Component
@RequiredArgsConstructor
public class NotificationSender {

  private static final int MAX_ATTEMPTS = 4;

  private final NotificationRepository notificationRepository;
  private final PushService pushService;

  /** 푸시를 받은 기기 수를 돌려준다 */
  public int send(UUID memberId, NotificationMessage message) {
    return send(List.of(memberId), message);
  }

  public int send(Collection<UUID> memberIds, NotificationMessage message) {
    return memberIds.isEmpty() ? 0 : push(notificationRepository.create(memberIds, message));
  }

  /** 같은 key의 알림을 하나로 묶어 몇 개가 왔는지 세고, 올 때마다 푸시를 보낸다 */
  public void sendMerged(Collection<UUID> memberIds, NotificationMessage message) {
    if (!memberIds.isEmpty()) {
      push(notificationRepository.merge(memberIds, message));
    }
  }

  /** 같은 key의 알림을 새 내용으로 바꾼다. 아직 읽지 않았으면 푸시를 다시 보내지 않는다 */
  public void sendReplacing(UUID memberId, NotificationMessage message) {
    push(notificationRepository.replace(List.of(memberId), message));
  }

  /** 고른 기기에만 한 번 보내고 다시 보내지 않는다. 기기가 하나도 없으면 알림함에만 남는다 */
  List<DeviceDeliveryResponse> sendTest(UUID memberId, NotificationMessage message, List<UUID> deviceIds) {
    return notificationRepository.create(List.of(memberId), message).stream().flatMap(notification -> {
      Map<UUID, Outcome> outcomes = pushService.send(notification, deviceIds);
      int delivered = Collections.frequency(outcomes.values(), Outcome.SENT);
      PushStatus status = delivered > 0 ? PushStatus.SENT : outcomes.containsValue(Outcome.FAILED) ? PushStatus.FAILED : PushStatus.NO_DEVICE;
      notificationRepository.saveResult(notification, status, delivered);
      return outcomes.entrySet().stream().map(outcome -> new DeviceDeliveryResponse(outcome.getKey(), outcome.getValue()));
    }).toList();
  }

  int push(List<Outgoing> notifications) {
    Map<UUID, PushResult> results = pushService.send(notifications);
    notifications.forEach(notification -> {
      PushResult result = results.get(notification.id());
      notificationRepository.saveResult(notification, toStatus(result, notification.attempts()), result.delivered());
    });
    return results.values().stream().mapToInt(PushResult::delivered).sum();
  }

  // 한 기기라도 받았으면 다시 보내지 않는다. 다시 보내면 받은 기기가 또 울린다
  private PushStatus toStatus(PushResult result, int attempts) {
    if (result.delivered() > 0) {
      return PushStatus.SENT;
    }
    if (result.failed() == 0) {
      return PushStatus.NO_DEVICE;
    }
    return attempts < MAX_ATTEMPTS ? PushStatus.PENDING : PushStatus.FAILED;
  }
}
