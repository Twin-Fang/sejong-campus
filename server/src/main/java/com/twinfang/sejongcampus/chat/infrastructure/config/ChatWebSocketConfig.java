package com.twinfang.sejongcampus.chat.infrastructure.config;

import com.twinfang.sejongcampus.member.application.service.PresenceRecorder;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.amqp.autoconfigure.RabbitProperties;
import org.springframework.boot.task.ThreadPoolTaskSchedulerBuilder;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.messaging.simp.config.ChannelRegistration;
import org.springframework.messaging.simp.config.MessageBrokerRegistry;
import org.springframework.scheduling.concurrent.ThreadPoolTaskExecutor;
import org.springframework.scheduling.concurrent.ThreadPoolTaskScheduler;
import org.springframework.web.socket.config.annotation.EnableWebSocketMessageBroker;
import org.springframework.web.socket.config.annotation.StompEndpointRegistry;
import org.springframework.web.socket.config.annotation.WebSocketMessageBrokerConfigurer;

/**
 * 채팅의 실시간 연결. 연결할 때 웹도 앱도 다른 API와 같은 세션 쿠키를 보내고, SecurityConfig가 확인한 회원이 이 연결의 주인이 된다.
 * 학교 사이트나 FCM을 기다리는 @Async 작업에 채팅이 밀리지 않게 스레드 풀을 따로 둔다
 */
@Configuration
@EnableWebSocketMessageBroker
public class ChatWebSocketConfig implements WebSocketMessageBrokerConfigurer {

  public static final String PUBLISH_EXECUTOR = "chatPublishExecutor";

  private static final int THREADS = Runtime.getRuntime().availableProcessors() * 2;
  private static final int MAX_WAITING_MESSAGES = 10_000;

  private final RabbitProperties rabbitProperties;
  private final int stompPort;
  private final String[] allowedOrigins;
  private final PresenceRecorder presenceRecorder;

  public ChatWebSocketConfig(RabbitProperties rabbitProperties, @Value("${app.chat.stomp-port}") int stompPort,
      @Value("${app.web.allowed-origins}") String[] allowedOrigins, PresenceRecorder presenceRecorder) {
    this.rabbitProperties = rabbitProperties;
    this.stompPort = stompPort;
    this.allowedOrigins = allowedOrigins;
    this.presenceRecorder = presenceRecorder;
  }

  @Override
  public void registerStompEndpoints(StompEndpointRegistry registry) {
    registry.addEndpoint("/api/chat/ws").setAllowedOrigins(allowedOrigins);
  }

  @Override
  public void configureMessageBroker(MessageBrokerRegistry registry) {
    String username = rabbitProperties.determineUsername();
    String password = rabbitProperties.determinePassword();
    String virtualHost = rabbitProperties.determineVirtualHost();
    registry.enableStompBrokerRelay("/topic/")
        .setRelayHost(rabbitProperties.determineHost())
        .setRelayPort(stompPort)
        .setSystemLogin(username)
        .setSystemPasscode(password)
        .setClientLogin(username)
        .setClientPasscode(password)
        .setVirtualHost(virtualHost == null ? "/" : virtualHost);
  }

  @Override
  public void configureClientInboundChannel(ChannelRegistration registration) {
    registration.executor(createExecutor("chat-in-")).interceptors(new ChatChannelInterceptor(presenceRecorder));
  }

  @Override
  public void configureClientOutboundChannel(ChannelRegistration registration) {
    registration.executor(createExecutor("chat-out-"));
  }

  @Bean(PUBLISH_EXECUTOR)
  public ThreadPoolTaskExecutor chatPublishExecutor() {
    ThreadPoolTaskExecutor executor = createExecutor("chat-publish-");
    executor.setQueueCapacity(MAX_WAITING_MESSAGES);
    return executor;
  }

  // WebSocket이 스케줄러를 하나 만들어 기본 스케줄러가 사라진다. @Scheduled가 전처럼 한 스레드에서 돌게 다시 둔다
  @Bean
  public ThreadPoolTaskScheduler taskScheduler(ThreadPoolTaskSchedulerBuilder builder) {
    return builder.build();
  }

  private ThreadPoolTaskExecutor createExecutor(String threadNamePrefix) {
    ThreadPoolTaskExecutor executor = new ThreadPoolTaskExecutor();
    executor.setThreadNamePrefix(threadNamePrefix);
    executor.setCorePoolSize(THREADS);
    executor.setMaxPoolSize(THREADS);
    return executor;
  }
}
