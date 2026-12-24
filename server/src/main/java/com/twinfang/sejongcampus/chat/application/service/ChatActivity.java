package com.twinfang.sejongcampus.chat.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.time.Duration;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.function.Supplier;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataAccessException;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;

/** 방을 보고 있는지와 도배 제한. Redis에만 두고, Redis가 없으면 아무도 보고 있지 않고 도배도 없는 것으로 본다 */
@Slf4j
@Component
@RequiredArgsConstructor
public class ChatActivity {

  private static final String PREFIX = "sejong-campus:chat:";
  // 화면이 20초마다 알린다. 앱이 갑자기 꺼지면 이 시간이 지난 뒤부터 푸시를 받는다
  private static final Duration VIEWING_LIFETIME = Duration.ofSeconds(45);
  private static final Duration RATE_WINDOW = Duration.ofSeconds(10);
  private static final int MAX_MESSAGES_PER_WINDOW = 20;
  // Redis가 멈췄을 때 메시지마다 시간 제한만큼 기다리지 않게 잠시 쓰지 않는다
  private static final Duration RETRY_DELAY = Duration.ofSeconds(10);

  private final StringRedisTemplate redisTemplate;

  private volatile Instant retryAt = Instant.MIN;

  public void startViewing(UUID roomId, UUID memberId) {
    call(() -> {
      redisTemplate.opsForValue().set(viewingKey(roomId, memberId), "1", VIEWING_LIFETIME);
      return null;
    }, null);
  }

  public void stopViewing(UUID roomId, UUID memberId) {
    call(() -> redisTemplate.delete(viewingKey(roomId, memberId)), null);
  }

  public Set<UUID> findViewers(UUID roomId, Collection<UUID> memberIds) {
    List<UUID> members = List.copyOf(memberIds);
    List<String> values = call(() -> redisTemplate.opsForValue().multiGet(
        members.stream().map(memberId -> viewingKey(roomId, memberId)).toList()), null);
    return values == null ? Set.of()
        : IntStream.range(0, members.size()).filter(i -> values.get(i) != null).mapToObj(members::get).collect(Collectors.toSet());
  }

  public void requireNotFlooding(UUID memberId) {
    String key = PREFIX + "rate:" + memberId + ":" + Instant.now().getEpochSecond() / RATE_WINDOW.toSeconds();
    long count = call(() -> {
      Long sent = redisTemplate.opsForValue().increment(key);
      redisTemplate.expire(key, RATE_WINDOW);
      return sent;
    }, 0L);
    if (count > MAX_MESSAGES_PER_WINDOW) {
      throw new CustomException(ErrorCode.CHAT_TOO_FAST);
    }
  }

  private String viewingKey(UUID roomId, UUID memberId) {
    return PREFIX + "viewing:" + roomId + ":" + memberId;
  }

  private <T> T call(Supplier<T> command, T fallback) {
    if (Instant.now().isBefore(retryAt)) {
      return fallback;
    }
    try {
      return command.get();
    } catch (DataAccessException e) {
      retryAt = Instant.now().plus(RETRY_DELAY);
      log.warn("Redis를 쓰지 못해 채팅의 접속 여부와 도배 제한을 잠시 건너뜁니다: {}", e.getMessage());
      return fallback;
    }
  }
}
