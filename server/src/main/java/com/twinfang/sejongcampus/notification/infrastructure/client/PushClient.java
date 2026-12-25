package com.twinfang.sejongcampus.notification.infrastructure.client;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.messaging.AndroidConfig;
import com.google.firebase.messaging.AndroidNotification;
import com.google.firebase.messaging.ApnsConfig;
import com.google.firebase.messaging.Aps;
import com.google.firebase.messaging.FirebaseMessaging;
import com.google.firebase.messaging.FirebaseMessagingException;
import com.google.firebase.messaging.Message;
import com.google.firebase.messaging.MessagingErrorCode;
import com.google.firebase.messaging.Notification;
import com.google.firebase.messaging.SendResponse;
import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.IntStream;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Component;

// 기기 토큰은 로그에 남기지 않는다
@Slf4j
@Component
public class PushClient {

  private static final int MAX_MESSAGES = 500; // FCM이 한 번에 받는 수

  // 키가 없으면 null이고 알림만 보내지 못한다
  private final FirebaseMessaging messaging;

  // 안드로이드는 소리를 알림 채널로 정한다. 앱이 이 이름으로 소리 없는 채널을 만들어 둔다
  private static final String QUIET_CHANNEL = "QUIET";

  /** channel은 도메인 이름이고, threadId는 iOS가 알림을 모아 보여 주는 단위로 없으면 null이다. data는 알림을 눌렀을 때 앱이 열 화면을 정하는 값이다 */
  public record Push(UUID notificationId, String token, String title, String body, String channel, boolean quiet, int badge,
      String threadId, Map<String, String> data) {
  }

  public enum Outcome {
    SENT,
    EXPIRED,
    FAILED
  }

  public record Delivery(Push push, Outcome outcome) {
  }

  public PushClient(@Value("${app.firebase.credentials}") Resource credentials) throws IOException {
    if (!credentials.exists()) {
      log.warn("Firebase 키가 없어 앱 알림을 보내지 않습니다");
      messaging = null;
      return;
    }
    try (InputStream key = credentials.getInputStream()) {
      messaging = FirebaseMessaging.getInstance(FirebaseApp.initializeApp(
          FirebaseOptions.builder().setCredentials(GoogleCredentials.fromStream(key)).build()));
    }
  }

  /** 키가 없거나 FCM에 닿지 못한 것은 FAILED로 돌려준다 */
  public List<Delivery> send(List<Push> pushes) {
    List<Delivery> deliveries = new ArrayList<>();
    for (int from = 0; from < pushes.size(); from += MAX_MESSAGES) {
      deliveries.addAll(sendPart(pushes.subList(from, Math.min(from + MAX_MESSAGES, pushes.size()))));
    }
    return deliveries;
  }

  private List<Delivery> sendPart(List<Push> pushes) {
    if (messaging == null) {
      return pushes.stream().map(push -> new Delivery(push, Outcome.FAILED)).toList();
    }
    try {
      List<SendResponse> responses = messaging.sendEach(pushes.stream().map(this::toMessage).toList()).getResponses();
      return IntStream.range(0, pushes.size()).mapToObj(i -> new Delivery(pushes.get(i), toOutcome(responses.get(i)))).toList();
    } catch (FirebaseMessagingException e) {
      log.error("FCM에 알림을 보내지 못했습니다: {}", e.getErrorCode());
      return pushes.stream().map(push -> new Delivery(push, Outcome.FAILED)).toList();
    }
  }

  private Outcome toOutcome(SendResponse response) {
    if (response.isSuccessful()) {
      return Outcome.SENT;
    }
    return isExpired(response.getException()) ? Outcome.EXPIRED : Outcome.FAILED;
  }

  // 같은 알림을 다시 보내도 기기에는 하나만 남게 알림 id로 묶는다. 채팅은 방마다 알림이 하나라 새 메시지가 앞의 것을 바꾼다
  private Message toMessage(Push push) {
    String id = push.notificationId().toString();
    Aps.Builder aps = Aps.builder().setBadge(push.badge()).setThreadId(push.threadId());
    if (!push.quiet()) {
      aps.setSound("default");
    }
    return Message.builder()
        .setToken(push.token())
        .setNotification(Notification.builder().setTitle(push.title()).setBody(push.body()).build())
        .putAllData(push.data())
        .setAndroidConfig(AndroidConfig.builder().setNotification(AndroidNotification.builder()
            .setChannelId(push.quiet() ? QUIET_CHANNEL : push.channel()).setTag(id).build()).build())
        .setApnsConfig(ApnsConfig.builder().putHeader("apns-collapse-id", id).setAps(aps.build()).build())
        .build();
  }

  // INVALID_ARGUMENT는 우리가 보낸 내용이 틀렸을 때도 나오므로 토큰을 지우지 않는다
  private boolean isExpired(FirebaseMessagingException e) {
    log.warn("알림을 받지 못한 기기가 있습니다: {} {}", e.getErrorCode(), e.getMessagingErrorCode());
    return e.getMessagingErrorCode() == MessagingErrorCode.UNREGISTERED
        || e.getMessagingErrorCode() == MessagingErrorCode.SENDER_ID_MISMATCH;
  }
}
