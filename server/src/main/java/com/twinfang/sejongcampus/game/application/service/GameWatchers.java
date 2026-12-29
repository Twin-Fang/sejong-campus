package com.twinfang.sejongcampus.game.application.service;

import java.time.Duration;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataAccessException;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;

/** 방을 구경하는 화면의 수. Redis에만 두고 누구인지는 남기지 않는다. Redis가 없으면 0으로 본다 */
@Slf4j
@Component
@RequiredArgsConstructor
public class GameWatchers {

  private static final String PREFIX = "sejong-campus:game:watchers:";
  private static final Duration LIFETIME = Duration.ofSeconds(10);

  private final StringRedisTemplate redisTemplate;

  /** watcherId는 구경하는 화면이 스스로 만든 값이고, 들어온 학생이면 null이다 */
  public int see(UUID roomId, UUID watcherId) {
    String key = PREFIX + roomId;
    try {
      if (watcherId != null) {
        redisTemplate.opsForZSet().add(key, watcherId.toString(), System.currentTimeMillis());
        redisTemplate.expire(key, LIFETIME);
      }
      Long count = redisTemplate.opsForZSet().count(key, System.currentTimeMillis() - LIFETIME.toMillis(), Double.POSITIVE_INFINITY);
      return count == null ? 0 : count.intValue();
    } catch (DataAccessException e) {
      log.warn("Redis를 쓰지 못해 구경하는 사람을 세지 않습니다: {}", e.getMessage());
      return 0;
    }
  }
}
