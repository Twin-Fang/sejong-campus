package com.twinfang.sejongcampus.adminalert.application.service;

import com.twinfang.sejongcampus.adminalert.application.dto.response.AlertDeliveryResponse;
import com.twinfang.sejongcampus.adminalert.application.dto.response.AlertDeliveryResponse.MailResult;
import com.twinfang.sejongcampus.adminalert.core.AdminAlert;
import com.twinfang.sejongcampus.adminalert.infrastructure.client.AdminMailer;
import com.twinfang.sejongcampus.adminalert.infrastructure.entity.AlertContact;
import com.twinfang.sejongcampus.adminalert.infrastructure.repository.AlertContactRepository;
import com.twinfang.sejongcampus.adminalert.infrastructure.repository.AlertCooldownRepository;
import com.twinfang.sejongcampus.appadmin.infrastructure.repository.AppAdminRepository;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.notification.application.service.NotificationSender;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import java.time.Duration;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.MailAuthenticationException;
import org.springframework.mail.MailException;
import org.springframework.stereotype.Component;

/** 등록한 관리자 모두에게 메일과 푸시를 보낸다. 여기서 난 문제는 warn으로만 남겨 오류 알림이 되풀이되지 않게 한다 */
@Slf4j
@Component
@RequiredArgsConstructor
public class AdminAlertSender {

  private static final Duration COOLDOWN = Duration.ofHours(1);

  private final AlertContactRepository alertContactRepository;
  private final AlertCooldownRepository alertCooldownRepository;
  private final AdminMailer adminMailer;
  private final MemberRepository memberRepository;
  private final AppAdminRepository appAdminRepository;
  private final NotificationSender notificationSender;

  @Value("${app.web.allowed-origins}")
  private List<String> webOrigins;

  /** 급한 일. 같은 key는 1시간에 한 번만 보내고, 그동안 넘긴 횟수를 다음 알림에 적는다 */
  public void sendUrgent(String key, AdminAlert alert) {
    alertCooldownRepository.claim(key, COOLDOWN).ifPresent(skipped -> send(skipped == 0 ? alert
        : new AdminAlert(alert.title(), alert.body() + "\n지난 알림 뒤로 %d번 더 있었어요.".formatted(skipped), alert.path(), alert.appPath())));
  }

  public void send(AdminAlert alert) {
    alertContactRepository.findAllByOrderByCreatedAt().forEach(contact -> {
      try {
        send(contact, alert);
      } catch (RuntimeException e) {
        // 한 사람에게 보내지 못해도 나머지에게는 보낸다
        log.warn("관리자 알림을 보내지 못했습니다", e);
      }
    });
  }

  AlertDeliveryResponse send(AlertContact contact, AdminAlert alert) {
    MailResult mail = contact.isMailEnabled() ? sendMail(contact.getEmail(), alert) : MailResult.OFF;
    return new AlertDeliveryResponse(mail, contact.isPushEnabled() ? push(contact.getStudentId(), alert) : 0);
  }

  private MailResult sendMail(String to, AdminAlert alert) {
    if (!adminMailer.isReady()) {
      return MailResult.NOT_READY;
    }
    try {
      adminMailer.send(to, "[세종캠퍼스 관리자] " + alert.title(), "%s\n\n확인하기: %s%s".formatted(alert.body(), webOrigins.getFirst(), alert.path()));
      return MailResult.SENT;
    } catch (MailAuthenticationException e) {
      log.warn("관리자 메일 계정으로 로그인하지 못했습니다");
      return MailResult.WRONG_ACCOUNT;
    } catch (MailException e) {
      // 메시지에는 받는 주소가 들어 있을 수 있다
      log.warn("관리자 메일을 보내지 못했습니다: {}", e.getClass().getSimpleName());
      return MailResult.FAILED;
    }
  }

  // 앱에 관리 화면이 없는 사람에게는 path를 넣지 않아 알림함에서 내용만 보게 한다
  private int push(String studentId, AdminAlert alert) {
    return memberRepository.findByStudentIdAndConsentedAtIsNotNull(studentId)
        .map(member -> notificationSender.send(member.getId(), NotificationMessage.of(NotificationDomain.SERVICE,
            "ADMIN_ALERT:" + UUID.randomUUID(), "[관리자] " + alert.title(), alert.body(),
            appAdminRepository.findName(member.getId()).isPresent() ? alert.appPath() : null)))
        .orElse(0);
  }
}
