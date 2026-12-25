package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.notification.core.DevicePlatform;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.infrastructure.client.PushClient;
import com.twinfang.sejongcampus.notification.infrastructure.client.PushClient.Delivery;
import com.twinfang.sejongcampus.notification.infrastructure.client.PushClient.Outcome;
import com.twinfang.sejongcampus.notification.infrastructure.client.PushClient.Push;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository.Outgoing;
import com.twinfang.sejongcampus.notification.infrastructure.repository.PushDeviceRepository;
import com.twinfang.sejongcampus.notification.infrastructure.repository.PushDeviceRepository.Device;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class PushService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final String NOTICE_PATH = "/notices/";

  private final PushDeviceRepository pushDeviceRepository;
  private final NotificationSettingService notificationSettingService;
  private final PushClient pushClient;

  /** 알림 하나를 받은 기기 수와 받지 못한 기기 수. 앱을 지운 기기는 어느 쪽에도 세지 않는다 */
  public record PushResult(int delivered, int failed) {
  }

  public void registerDevice(UUID memberId, String token, DevicePlatform platform) {
    pushDeviceRepository.save(memberId, token, platform);
  }

  public void removeDevice(String token) {
    pushDeviceRepository.delete(List.of(token));
  }

  /** 알림마다 받을 학생의 모든 기기로 보낸다. 앱을 지운 기기는 정리한다 */
  public Map<UUID, PushResult> send(List<Outgoing> notifications) {
    if (notifications.isEmpty()) {
      return Map.of();
    }
    List<UUID> memberIds = notifications.stream().map(Outgoing::memberId).distinct().toList();
    Map<UUID, NotificationSetting> settings = notificationSettingService.findAll(memberIds);
    Map<UUID, List<Device>> devices = pushDeviceRepository.findDevices(memberIds).stream().collect(Collectors.groupingBy(Device::memberId));
    LocalTime now = LocalTime.now(SEOUL);
    List<Push> pushes = notifications.stream()
        .flatMap(notification -> devices.getOrDefault(notification.memberId(), List.of()).stream()
            .map(device -> new Push(notification.id(), device.token(), notification.title(), notification.body(),
                notification.domain(), settings.get(notification.memberId()).isQuietAt(now), device.unread(),
                toThreadId(notification), toData(notification))))
        .toList();
    List<Delivery> deliveries = pushClient.send(pushes);
    List<String> expired = deliveries.stream().filter(delivery -> delivery.outcome() == Outcome.EXPIRED).map(delivery -> delivery.push().token()).toList();
    if (!expired.isEmpty()) {
      pushDeviceRepository.delete(expired);
    }
    Map<UUID, List<Delivery>> grouped = deliveries.stream().collect(Collectors.groupingBy(delivery -> delivery.push().notificationId()));
    return notifications.stream().collect(Collectors.toMap(Outgoing::id, notification -> {
      List<Delivery> results = grouped.getOrDefault(notification.id(), List.of());
      return new PushResult(count(results, Outcome.SENT), count(results, Outcome.FAILED));
    }));
  }

  private int count(List<Delivery> deliveries, Outcome outcome) {
    return (int) deliveries.stream().filter(delivery -> delivery.outcome() == outcome).count();
  }

  private String toThreadId(Outgoing notification) {
    return NotificationDomain.CHAT.name().equals(notification.domain()) ? notification.path() : null;
  }

  // path를 모르는 이전 앱은 noticeId로 공지를 연다
  private Map<String, String> toData(Outgoing notification) {
    Map<String, String> data = new HashMap<>(Map.of("notificationId", notification.id().toString()));
    if (notification.path() != null) {
      data.put("path", notification.path());
      if (notification.path().startsWith(NOTICE_PATH)) {
        data.put("noticeId", notification.path().substring(NOTICE_PATH.length()));
      }
    }
    return data;
  }
}
