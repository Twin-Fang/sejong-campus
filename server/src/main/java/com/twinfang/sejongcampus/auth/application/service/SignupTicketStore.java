package com.twinfang.sejongcampus.auth.application.service;

import com.twinfang.sejongcampus.academic.core.AcademicData;
import com.twinfang.sejongcampus.competency.core.Competency;
import com.twinfang.sejongcampus.member.core.PortalProfile;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

// 동의하기 전의 포털 값과 비밀번호, 역량 점수, 성적은 DB에 넣지 않고 메모리에만 잠시 둔다
@Component
public class SignupTicketStore {

  private static final Duration TICKET_TTL = Duration.ofMinutes(30);

  // password는 저장하지 않을 계정이면 null이다
  public record Pending(
      PortalProfile profile, String password, CompletableFuture<Optional<Competency>> competency,
      CompletableFuture<Optional<AcademicData>> academic, Instant expiresAt) {

    // 객체가 로그에 찍혀도 값이 남지 않게 한다
    @Override
    public String toString() {
      return "Pending";
    }
  }

  private final Map<String, Pending> tickets = new ConcurrentHashMap<>();

  public String put(PortalProfile profile, String password, CompletableFuture<Optional<Competency>> competency,
      CompletableFuture<Optional<AcademicData>> academic) {
    String ticket = UUID.randomUUID().toString();
    tickets.put(ticket, new Pending(profile, password, competency, academic, Instant.now().plus(TICKET_TTL)));
    return ticket;
  }

  // 가입하다 그만둔 학생의 비밀번호가 메모리에 남지 않게 한다
  @Scheduled(fixedDelay = 1, timeUnit = TimeUnit.MINUTES)
  void removeExpired() {
    Instant now = Instant.now();
    tickets.values().removeIf(pending -> pending.expiresAt().isBefore(now));
  }

  // 한 번만 꺼낼 수 있다
  public Optional<Pending> take(String ticket) {
    return Optional.ofNullable(tickets.remove(ticket))
        .filter(pending -> pending.expiresAt().isAfter(Instant.now()));
  }
}
