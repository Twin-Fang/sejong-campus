package com.twinfang.sejongcampus.event.infrastructure.repository;

import com.twinfang.sejongcampus.event.core.Eligibility;
import com.twinfang.sejongcampus.event.core.EntryTarget;
import java.time.Duration;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.script.DefaultRedisScript;
import org.springframework.data.redis.core.script.RedisScript;
import org.springframework.stereotype.Repository;

/**
 * 신청 순번을 정하는 Redis. 행사마다 셋을 둔다.
 * numbers는 회원마다의 순번이고 COUNTER 칸이 마지막 순번이다(한 키에 두어 하나만 사라지는 일이 없다).
 * pending은 아직 DB에 쓰지 않은 신청, access는 행사 화면을 열 때 확인한 신청 조건이다
 */
@Repository
@RequiredArgsConstructor
public class EntryQueueRepository {

  private static final String PREFIX = "sejong-campus:entry:";
  private static final String COUNTER = "#";
  // 여는 시각을 기다리는 동안 유지된다. 그사이 정지된 학생은 DB에 쓸 때 다시 거른다
  private static final Duration ACCESS_LIFETIME = Duration.ofHours(1);
  private static final Duration KEEP_AFTER_CLOSE = Duration.ofDays(1);

  private static final int NOT_READY = -1;
  private static final int NOT_CHECKED = -2;
  private static final int ENROLLMENT = -3;
  private static final int DEPARTMENT = -4;

  // 마지막 순번이 없거나 우리가 아는 것보다 작으면 비워졌거나 옛 상태로 돌아간 것이라 받지 않는다
  private static final RedisScript<List<Long>> APPLY = script("""
      local last = tonumber(redis.call('HGET', KEYS[1], '#') or '-1')
      if last < tonumber(ARGV[2]) then return {%d, 0} end
      local mine = redis.call('HGET', KEYS[1], ARGV[1])
      if mine then return {tonumber(mine), 1} end
      local access = tonumber(redis.call('GET', KEYS[3]) or '%d')
      if access < 0 then return {access, 0} end
      local number = redis.call('HINCRBY', KEYS[1], '#', 1)
      redis.call('HSET', KEYS[1], ARGV[1], number)
      redis.call('ZADD', KEYS[2], number, ARGV[1] .. '|' .. ARGV[3])
      return {number, 0}""".formatted(NOT_READY, NOT_CHECKED));

  // 다른 서버가 먼저 채우고 접수를 이어 갔으면 덮어쓰지 않는다
  private static final RedisScript<List<Long>> LOAD = script("""
      local last = tonumber(redis.call('HGET', KEYS[1], '#') or '-1')
      if last < tonumber(ARGV[1]) then
        redis.call('DEL', KEYS[1])
        redis.call('HSET', KEYS[1], '#', ARGV[1])
        for i = 3, #ARGV, 2 do redis.call('HSET', KEYS[1], ARGV[i], ARGV[i + 1]) end
      end
      redis.call('EXPIREAT', KEYS[1], ARGV[2])
      return {}""");

  private final StringRedisTemplate redisTemplate;

  /** 아직 DB에 쓰지 않았을 수 있는 신청 */
  public record Applied(UUID memberId, int number, Instant appliedAt) {
  }

  /** outcome이 ACCEPTED일 때만 number가 있다. repeated는 전에 받은 신청이라는 뜻이다 */
  public record Ticket(Outcome outcome, int number, boolean repeated) {
  }

  public enum Outcome {
    ACCEPTED, NOT_READY, NOT_CHECKED, ENROLLMENT, DEPARTMENT
  }

  public Ticket apply(EntryTarget target, UUID memberId, int knownNumber, Instant now) {
    List<Long> result = redisTemplate.execute(APPLY, List.of(numbersKey(target.id()), pendingKey(target.id()), accessKey(target, memberId)),
        memberId.toString(), String.valueOf(knownNumber), String.valueOf(now.toEpochMilli()));
    int number = result.getFirst().intValue();
    return switch (number) {
      case NOT_READY -> new Ticket(Outcome.NOT_READY, 0, false);
      case NOT_CHECKED -> new Ticket(Outcome.NOT_CHECKED, 0, false);
      case ENROLLMENT -> new Ticket(Outcome.ENROLLMENT, 0, false);
      case DEPARTMENT -> new Ticket(Outcome.DEPARTMENT, 0, false);
      default -> new Ticket(Outcome.ACCEPTED, number, result.getLast() == 1);
    };
  }

  public void saveAccess(EntryTarget target, UUID memberId, Eligibility eligibility) {
    int value = switch (eligibility) {
      case OK -> 1;
      case ENROLLMENT -> ENROLLMENT;
      case DEPARTMENT -> DEPARTMENT;
    };
    redisTemplate.opsForValue().set(accessKey(target, memberId), String.valueOf(value), ACCESS_LIFETIME);
  }

  /** 접수할 수 있는지. 비워졌거나 옛 상태로 돌아갔으면 거짓이다 */
  public boolean isReady(UUID eventId, int knownNumber) {
    Object last = redisTemplate.opsForHash().get(numbersKey(eventId), COUNTER);
    return last != null && Integer.parseInt(last.toString()) >= knownNumber;
  }

  /** DB에 있는 순번으로 다시 채운다 */
  public void load(EntryTarget target, int lastNumber, Map<UUID, Integer> numbers) {
    Stream<String> head = Stream.of(String.valueOf(lastNumber), String.valueOf(target.closesAt().plus(KEEP_AFTER_CLOSE).getEpochSecond()));
    Stream<String> members = numbers.entrySet().stream().flatMap(it -> Stream.of(it.getKey().toString(), it.getValue().toString()));
    redisTemplate.execute(LOAD, List.of(numbersKey(target.id())), Stream.concat(head, members).toArray());
  }

  public List<Applied> findPending(UUID eventId, int size) {
    return redisTemplate.opsForZSet().rangeWithScores(pendingKey(eventId), 0, size - 1).stream().map(it -> {
      String[] value = it.getValue().split("\\|");
      return new Applied(UUID.fromString(value[0]), it.getScore().intValue(), Instant.ofEpochMilli(Long.parseLong(value[1])));
    }).toList();
  }

  public void removePending(UUID eventId, Collection<Applied> applied) {
    redisTemplate.opsForZSet().remove(pendingKey(eventId),
        applied.stream().map(it -> it.memberId() + "|" + it.appliedAt().toEpochMilli()).toArray());
  }

  private static String numbersKey(UUID eventId) {
    return PREFIX + eventId + ":numbers";
  }

  private static String pendingKey(UUID eventId) {
    return PREFIX + eventId + ":pending";
  }

  private static String accessKey(EntryTarget target, UUID memberId) {
    return PREFIX + target.id() + ":access:" + target.conditionKey() + ":" + memberId;
  }

  @SuppressWarnings("unchecked")
  private static RedisScript<List<Long>> script(String text) {
    return new DefaultRedisScript<>(text, (Class<List<Long>>) (Class<?>) List.class);
  }
}
