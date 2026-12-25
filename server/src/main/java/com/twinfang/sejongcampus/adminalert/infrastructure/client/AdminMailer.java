package com.twinfang.sejongcampus.adminalert.infrastructure.client;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import java.nio.charset.StandardCharsets;
import java.util.Properties;
import lombok.RequiredArgsConstructor;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSenderImpl;
import org.springframework.stereotype.Component;

/** 관리자 설정의 Gmail 계정으로 메일을 보낸다. 계정을 바꾸면 다음 메일부터 바로 쓴다 */
@Component
@RequiredArgsConstructor
public class AdminMailer {

  private static final String HOST = "smtp.gmail.com";
  private static final int PORT = 587;
  private static final String TIMEOUT_MILLIS = "10000";

  private final SettingService settingService;

  public boolean isReady() {
    return !getSender().isEmpty() && settingService.getSecret(SettingDefinition.MAIL_APP_PASSWORD).isPresent();
  }

  /** 보내지 못하면 MailException을 던진다 */
  public void send(String to, String title, String text) {
    SimpleMailMessage message = new SimpleMailMessage();
    message.setFrom(getSender());
    message.setTo(to);
    message.setSubject(title);
    message.setText(text);
    createSender().send(message);
  }

  private String getSender() {
    return settingService.getText(SettingDefinition.MAIL_SENDER);
  }

  private JavaMailSenderImpl createSender() {
    JavaMailSenderImpl sender = new JavaMailSenderImpl();
    sender.setHost(HOST);
    sender.setPort(PORT);
    sender.setUsername(getSender());
    // 구글은 앱 비밀번호를 네 글자씩 띄어 보여 준다
    sender.setPassword(settingService.getSecret(SettingDefinition.MAIL_APP_PASSWORD).orElse("").replace(" ", ""));
    sender.setDefaultEncoding(StandardCharsets.UTF_8.name());
    Properties properties = sender.getJavaMailProperties();
    properties.setProperty("mail.smtp.auth", "true");
    properties.setProperty("mail.smtp.starttls.enable", "true");
    properties.setProperty("mail.smtp.starttls.required", "true");
    properties.setProperty("mail.smtp.connectiontimeout", TIMEOUT_MILLIS);
    properties.setProperty("mail.smtp.timeout", TIMEOUT_MILLIS);
    properties.setProperty("mail.smtp.writetimeout", TIMEOUT_MILLIS);
    return sender;
  }
}
