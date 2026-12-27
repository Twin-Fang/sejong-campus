package com.twinfang.sejongcampus.adminalert.application.service;

import ch.qos.logback.classic.Level;
import ch.qos.logback.classic.Logger;
import ch.qos.logback.classic.LoggerContext;
import ch.qos.logback.classic.spi.ILoggingEvent;
import ch.qos.logback.classic.spi.ThrowableProxy;
import ch.qos.logback.core.AppenderBase;
import com.twinfang.sejongcampus.adminalert.core.AdminAlert;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import jakarta.annotation.PostConstruct;
import jakarta.annotation.PreDestroy;
import java.util.Arrays;
import java.util.concurrent.ArrayBlockingQueue;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.ThreadPoolExecutor;
import java.util.concurrent.TimeUnit;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

/** ERROR 로그를 관리자에게 알린다. 요청뿐 아니라 예약 작업에서 난 오류도 로그에는 모두 남는다 */
@Slf4j
@Component
@RequiredArgsConstructor
class ErrorAlertAppender extends AppenderBase<ILoggingEvent> {

  private static final String OUR_PACKAGE = "com.twinfang.sejongcampus";
  private static final int QUEUE_SIZE = 50;

  private final AdminAlertSender adminAlertSender;
  // 메일을 보내는 동안 로그를 남기는 쪽이 기다리지 않게 따로 보낸다. 오류가 쏟아지면 넘치는 것은 버린다
  private final ExecutorService executor = new ThreadPoolExecutor(1, 1, 0, TimeUnit.SECONDS,
      new ArrayBlockingQueue<>(QUEUE_SIZE), new ThreadPoolExecutor.DiscardPolicy());

  @PostConstruct
  void attach() {
    LoggerContext context = (LoggerContext) LoggerFactory.getILoggerFactory();
    setContext(context);
    start();
    context.getLogger(Logger.ROOT_LOGGER_NAME).addAppender(this);
  }

  @PreDestroy
  void detach() {
    ((LoggerContext) LoggerFactory.getILoggerFactory()).getLogger(Logger.ROOT_LOGGER_NAME).detachAppender(this);
    executor.shutdown();
  }

  @Override
  protected void append(ILoggingEvent event) {
    Throwable cause = event.getThrowableProxy() instanceof ThrowableProxy proxy ? proxy.getThrowable() : null;
    if (event.getLevel().isGreaterOrEqual(Level.ERROR) && !isOutside(cause)) {
      executor.execute(() -> alert(event.getLoggerName(), cause));
    }
  }

  // 학교 포털처럼 바깥 서비스에 연결하지 못한 것은 우리가 고칠 수 없다
  private boolean isOutside(Throwable cause) {
    return cause instanceof CustomException e && e.getErrorCode() != ErrorCode.INTERNAL_SERVER_ERROR;
  }

  // 로그 문장과 예외 메시지에는 학생 정보가 섞일 수 있어 종류와 위치만 보낸다
  private void alert(String loggerName, Throwable cause) {
    String type = cause == null ? "오류 로그" : cause.getClass().getSimpleName();
    String place = cause == null ? simpleName(loggerName) : findPlace(cause, loggerName);
    String key = "ERROR:%s:%s".formatted(type, place);
    try {
      adminAlertSender.sendUrgent(key.substring(0, Math.min(key.length(), 200)),
          new AdminAlert("서버에서 오류가 났어요", "종류: %s\n위치: %s".formatted(type, place), "/admin/logs"));
    } catch (RuntimeException e) {
      log.warn("오류를 관리자에게 알리지 못했습니다: {}", e.getClass().getSimpleName());
    }
  }

  private String findPlace(Throwable cause, String loggerName) {
    return Arrays.stream(cause.getStackTrace()).filter(frame -> frame.getClassName().startsWith(OUR_PACKAGE)).findFirst()
        .map(frame -> frame.getFileName() + ":" + frame.getLineNumber()).orElseGet(() -> simpleName(loggerName));
  }

  private String simpleName(String loggerName) {
    return loggerName.substring(loggerName.lastIndexOf('.') + 1);
  }
}
