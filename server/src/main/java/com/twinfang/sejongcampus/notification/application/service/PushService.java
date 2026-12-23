package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.notification.core.DevicePlatform;
import com.twinfang.sejongcampus.notification.infrastructure.client.PushClient;
import com.twinfang.sejongcampus.notification.infrastructure.repository.PushDeviceRepository;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class PushService {

  private final PushDeviceRepository pushDeviceRepository;
  private final PushClient pushClient;

  public void registerDevice(UUID memberId, String token, DevicePlatform platform) {
    pushDeviceRepository.save(memberId, token, platform);
  }

  public void removeDevice(String token) {
    pushDeviceRepository.delete(List.of(token));
  }

  // 알림을 받은 기기 수를 돌려주고, 앱을 지운 기기는 정리한다
  public int send(Collection<UUID> memberIds, String title, String body, Map<String, String> data) {
    if (memberIds.isEmpty()) {
      return 0;
    }
    List<String> tokens = pushDeviceRepository.findTokens(memberIds);
    PushClient.Result result = pushClient.send(tokens, title, body, data);
    if (!result.expiredTokens().isEmpty()) {
      pushDeviceRepository.delete(result.expiredTokens());
    }
    return result.sent();
  }
}
