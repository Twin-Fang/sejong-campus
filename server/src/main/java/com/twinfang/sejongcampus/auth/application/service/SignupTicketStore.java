package com.twinfang.sejongcampus.auth.application.service;

import com.twinfang.sejongcampus.member.core.PortalProfile;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.stereotype.Component;

// 동의하기 전의 포털 값은 DB에 넣지 않고 메모리에만 잠시 둔다
@Component
public class SignupTicketStore {

  private static final Duration TICKET_TTL = Duration.ofMinutes(30);

  private record Pending(PortalProfile profile, Instant expiresAt) {
  }

  private final Map<String, Pending> tickets = new ConcurrentHashMap<>();

  public String put(PortalProfile profile) {
    Instant now = Instant.now();
    tickets.values().removeIf(pending -> pending.expiresAt().isBefore(now));
    String ticket = UUID.randomUUID().toString();
    tickets.put(ticket, new Pending(profile, now.plus(TICKET_TTL)));
    return ticket;
  }

  // 한 번만 꺼낼 수 있다
  public Optional<PortalProfile> take(String ticket) {
    return Optional.ofNullable(tickets.remove(ticket))
        .filter(pending -> pending.expiresAt().isAfter(Instant.now()))
        .map(Pending::profile);
  }
}
