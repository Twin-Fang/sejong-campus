package com.twinfang.sejongcampus.notification.infrastructure.client;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.messaging.ApnsConfig;
import com.google.firebase.messaging.Aps;
import com.google.firebase.messaging.BatchResponse;
import com.google.firebase.messaging.FirebaseMessaging;
import com.google.firebase.messaging.FirebaseMessagingException;
import com.google.firebase.messaging.MessagingErrorCode;
import com.google.firebase.messaging.MulticastMessage;
import com.google.firebase.messaging.Notification;
import com.google.firebase.messaging.SendResponse;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Component;

// 기기 토큰은 로그에 남기지 않는다
@Slf4j
@Component
public class PushClient {

  private static final int MAX_TOKENS = 500; // FCM이 한 번에 받는 수

  // 키가 없으면 null이고 알림만 보내지 못한다
  private final FirebaseMessaging messaging;

  public record Result(int sent, List<String> expiredTokens) {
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

  // data는 알림을 눌렀을 때 앱이 열 화면을 정하는 값이다
  public Result send(List<String> tokens, String title, String body, Map<String, String> data) {
    if (messaging == null) {
      throw new CustomException(ErrorCode.PUSH_UNAVAILABLE);
    }
    int sent = 0;
    List<String> expired = new ArrayList<>();
    for (int from = 0; from < tokens.size(); from += MAX_TOKENS) {
      List<String> part = tokens.subList(from, Math.min(from + MAX_TOKENS, tokens.size()));
      BatchResponse response = sendPart(part, title, body, data);
      sent += response.getSuccessCount();
      for (int i = 0; i < part.size(); i++) {
        SendResponse result = response.getResponses().get(i);
        if (!result.isSuccessful() && isExpired(result.getException())) {
          expired.add(part.get(i));
        }
      }
    }
    return new Result(sent, expired);
  }

  private BatchResponse sendPart(List<String> tokens, String title, String body, Map<String, String> data) {
    try {
      return messaging.sendEachForMulticast(MulticastMessage.builder()
          .addAllTokens(tokens)
          .setNotification(Notification.builder().setTitle(title).setBody(body).build())
          .putAllData(data)
          .setApnsConfig(ApnsConfig.builder().setAps(Aps.builder().setSound("default").build()).build())
          .build());
    } catch (FirebaseMessagingException e) {
      log.error("FCM에 알림을 보내지 못했습니다: {}", e.getErrorCode());
      throw new CustomException(ErrorCode.PUSH_UNAVAILABLE);
    }
  }

  // INVALID_ARGUMENT는 우리가 보낸 내용이 틀렸을 때도 나오므로 토큰을 지우지 않는다
  private boolean isExpired(FirebaseMessagingException e) {
    log.warn("알림을 받지 못한 기기가 있습니다: {} {}", e.getErrorCode(), e.getMessagingErrorCode());
    return e.getMessagingErrorCode() == MessagingErrorCode.UNREGISTERED
        || e.getMessagingErrorCode() == MessagingErrorCode.SENDER_ID_MISMATCH;
  }
}
