package com.twinfang.sejongcampus.common.infrastructure.client;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.io.IOException;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.net.http.HttpResponse.BodyHandlers;
import java.time.Duration;
import java.util.ArrayDeque;
import java.util.Deque;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Predicate;
import java.util.function.Supplier;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.http.client.ClientHttpRequestInterceptor;
import org.springframework.stereotype.Component;

/**
 * 계정으로 접속하는 학교 사이트의 요청은 모두 여기를 거친다. 서버의 IP 하나로 나가므로 막히면 전체 학생이 학교 기능을 쓰지 못한다.
 * 사이트마다 동시 요청 수와 간격을 지키고, 학생이 기다리는 요청을 자동 수집보다 먼저 보내며, 막힌 것 같으면 잠시 멈춘다
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class SchoolGate {

  public static final String PORTAL = "portal.sejong.ac.kr";
  private static final String SIS = "sjpt.sejong.ac.kr";

  private record Limit(int concurrent, Duration gap) {
  }

  // 학교의 차단 기준을 몰라 정한 값이다. 성적 게시 기간에 몰리는 포털과 학사정보시스템은 조금 넉넉하게 둔다
  private static final Limit BASIC = new Limit(2, Duration.ofMillis(300));
  private static final Map<String, Limit> LIMITS = Map.of(
      PORTAL, new Limit(4, Duration.ofMillis(100)), SIS, new Limit(4, Duration.ofMillis(100)));
  // 앱은 10초 동안 답이 없으면 끊는다. 그 전에 접속이 많다고 알린다
  private static final Duration USER_WAIT = Duration.ofSeconds(5);
  private static final Duration BACKGROUND_WAIT = Duration.ofMinutes(1);
  private static final Duration PAUSE = Duration.ofMinutes(5);
  private static final int MAX_FAILURES = 5;

  private final ApplicationEventPublisher eventPublisher;
  private final Map<String, Site> sites = new ConcurrentHashMap<>();
  private final ThreadLocal<Boolean> background = ThreadLocal.withInitial(() -> false);

  @FunctionalInterface
  private interface Exchange<T> {
    T run() throws IOException, InterruptedException;
  }

  @FunctionalInterface
  private interface Status<T> {
    int of(T response) throws IOException;
  }

  public HttpResponse<String> send(HttpClient client, HttpRequest request) throws IOException, InterruptedException {
    return exchange(request.uri().getHost(), () -> client.send(request, BodyHandlers.ofString()), HttpResponse::statusCode);
  }

  /** RestClient로 보내는 요청에 건다 */
  public ClientHttpRequestInterceptor interceptor() {
    return (request, body, execution) -> {
      try {
        return exchange(request.getURI().getHost(), () -> execution.execute(request, body), response -> response.getStatusCode().value());
      } catch (InterruptedException e) {
        Thread.currentThread().interrupt();
        throw new IOException("학교 요청을 기다리다 중단됐습니다", e);
      }
    };
  }

  /** 라이브러리가 직접 보내 응답을 볼 수 없는 요청. 연결하지 못한 예외는 unreachable로 가린다 */
  public <T> T call(String host, Supplier<T> work, Predicate<RuntimeException> unreachable) {
    Site site = enter(host);
    try {
      T result = work.get();
      site.succeed();
      return result;
    } catch (RuntimeException e) {
      if (unreachable.test(e)) {
        site.fail();
      } else {
        site.succeed();
      }
      throw e;
    } finally {
      site.leave();
    }
  }

  /** 학생이 기다리지 않는 일. 학생의 요청에 자리를 비켜 주고 더 오래 기다린다 */
  public <T> T inBackground(Supplier<T> work) {
    background.set(true);
    try {
      return work.get();
    } finally {
      background.remove();
    }
  }

  public void inBackground(Runnable work) {
    inBackground(() -> {
      work.run();
      return null;
    });
  }

  /** 학교에 보내지 않고 여기서 돌려보낸 요청인지 */
  public static boolean isHeld(CustomException e) {
    return e.getErrorCode() == ErrorCode.SCHOOL_BUSY || e.getErrorCode() == ErrorCode.SCHOOL_PAUSED;
  }

  private <T> T exchange(String host, Exchange<T> exchange, Status<T> status) throws IOException, InterruptedException {
    Site site = enter(host);
    try {
      T response = exchange.run();
      site.record(status.of(response));
      return response;
    } catch (IOException e) {
      site.fail();
      throw e;
    } finally {
      site.leave();
    }
  }

  private Site enter(String host) {
    Site site = sites.computeIfAbsent(host, Site::new);
    try {
      site.enter(background.get());
      return site;
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
      throw new CustomException(ErrorCode.SCHOOL_BUSY);
    }
  }

  private final class Site {

    private final String host;
    private final Limit limit;
    private final Deque<Object> users = new ArrayDeque<>();
    private int running;
    private int failures;
    private long nextStart = System.nanoTime();
    private long pausedUntil = System.nanoTime();

    private Site(String host) {
      this.host = host;
      this.limit = LIMITS.getOrDefault(host, BASIC);
    }

    // 학생의 요청은 온 순서대로, 자동 수집은 기다리는 학생이 없을 때만 보낸다. 자동 수집은 한 자리를 늘 비워 둔다
    private synchronized void enter(boolean isBackground) throws InterruptedException {
      long deadline = System.nanoTime() + (isBackground ? BACKGROUND_WAIT : USER_WAIT).toNanos();
      Object ticket = new Object();
      if (!isBackground) {
        users.add(ticket);
      }
      try {
        while (true) {
          long now = System.nanoTime();
          if (pausedUntil - now > 0) {
            throw new CustomException(ErrorCode.SCHOOL_PAUSED);
          }
          boolean isMyTurn = isBackground ? users.isEmpty() && running < limit.concurrent() - 1
              : users.peek() == ticket && running < limit.concurrent();
          if (isMyTurn && nextStart - now <= 0) {
            running++;
            nextStart = now + limit.gap().toNanos();
            return;
          }
          if (deadline - now <= 0) {
            log.warn("{}에 보낼 요청이 밀려 보내지 않았습니다", host);
            throw new CustomException(ErrorCode.SCHOOL_BUSY);
          }
          long wait = isMyTurn ? Math.min(nextStart, deadline) - now : deadline - now;
          wait(Math.max(1, Duration.ofNanos(wait).toMillis()));
        }
      } finally {
        users.remove(ticket);
        notifyAll();
      }
    }

    private synchronized void leave() {
      running--;
      notifyAll();
    }

    // 403은 한 학생의 권한 문제일 수도 있어 이어질 때만 막힌 것으로 본다
    private void record(int status) {
      if (status == 429) {
        pause();
      } else if (status == 403) {
        fail();
      } else {
        succeed();
      }
    }

    private synchronized void succeed() {
      failures = 0;
    }

    private synchronized void fail() {
      if (++failures >= MAX_FAILURES) {
        pause();
      }
    }

    // 다시 시작한 뒤 첫 요청도 실패하면 바로 다시 멈춘다
    private synchronized void pause() {
      failures = MAX_FAILURES - 1;
      boolean isPaused = pausedUntil - System.nanoTime() > 0;
      pausedUntil = System.nanoTime() + PAUSE.toNanos();
      notifyAll();
      if (!isPaused) {
        log.warn("{}가 요청을 막았거나 답하지 않아 {}분 동안 보내지 않습니다", host, PAUSE.toMinutes());
        eventPublisher.publishEvent(new SchoolPaused(host));
      }
    }
  }
}
