package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.event.core.Eligibility;
import com.twinfang.sejongcampus.event.core.EntryTarget;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryQueueRepository;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryQueueRepository.Applied;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryQueueRepository.Outcome;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryQueueRepository.Ticket;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Semaphore;
import java.util.concurrent.TimeUnit;
import java.util.function.Function;
import java.util.function.Supplier;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataAccessException;

/** 여는 순간 몰리는 요청에 Redis로 순번을 준다. 행사 신청과 선착순 이벤트가 하나씩 따로 만들어 서로 막지 않는다 */
@Slf4j
@RequiredArgsConstructor
public class EntryGate {

  public static final int BATCH_SIZE = 500;

  // 신청이 몰려도 다른 기능이 쓸 자리를 남긴다. 톰캣의 스레드는 200개다
  private static final int MAX_CONCURRENT = 64;
  private static final int MAX_PRESSES = 10;
  // Redis가 멈췄을 때 요청마다 시간 제한만큼 기다리지 않게 잠시 받지 않는다
  private static final Duration RETRY_DELAY = Duration.ofSeconds(2);
  private static final Duration REBUILD_WAIT = Duration.ofSeconds(5);

  private final EntryQueueRepository queueRepository;
  private final Semaphore permits = new Semaphore(MAX_CONCURRENT);
  private final Map<UUID, Integer> presses = new ConcurrentHashMap<>();
  private final Map<UUID, Integer> knownNumbers = new ConcurrentHashMap<>();
  private volatile Instant pausedUntil = Instant.MIN;

  /** 다시 채울 때 쓰는, DB에 있는 번호 */
  public record Saved(int lastNumber, Map<UUID, Integer> numbers) {
  }

  public void press(UUID memberId) {
    if (presses.merge(memberId, 1, Integer::sum) > MAX_PRESSES) {
      throw new CustomException(ErrorCode.ENTRY_TOO_FAST);
    }
  }

  public void forgetPresses() {
    presses.clear();
  }

  /** 순번을 받아 next에 넘긴다. 같은 사람이 다시 부르면 같은 순번이다. next가 끝날 때까지 자리를 하나 쓴다 */
  public <T> T apply(EntryTarget target, UUID memberId, Instant now, Function<Ticket, T> next) {
    if (now.isBefore(pausedUntil)) {
      throw new CustomException(ErrorCode.ENTRY_PAUSED);
    }
    if (!permits.tryAcquire()) {
      throw new CustomException(ErrorCode.ENTRY_BUSY);
    }
    try {
      Ticket ticket = take(target, memberId, now);
      if (ticket.outcome() == Outcome.NOT_READY) {
        throw new CustomException(ErrorCode.ENTRY_PAUSED);
      }
      if (ticket.outcome() == Outcome.ACCEPTED && !ticket.repeated()) {
        knownNumbers.merge(target.id(), ticket.number(), Math::max);
      }
      return next.apply(ticket);
    } finally {
      permits.release();
    }
  }

  /** 누를 때 DB를 읽지 않도록, 화면을 열 때 확인한 조건을 둔다. 두지 못하면 누를 때 화면을 다시 열게 된다 */
  public void saveAccess(EntryTarget target, UUID memberId, Eligibility eligibility) {
    if (Instant.now().isBefore(pausedUntil)) {
      return;
    }
    try {
      queueRepository.saveAccess(target, memberId, eligibility);
    } catch (DataAccessException e) {
      pause(e);
    }
  }

  /** Redis가 비워졌거나 옛 상태로 돌아갔으면 DB의 것으로 다시 채운다. 그동안은 접수를 멈춘다 */
  public void prepare(EntryTarget target, Supplier<Saved> save) throws InterruptedException {
    if (queueRepository.isReady(target.id(), knownNumber(target))) {
      return;
    }
    if (!permits.tryAcquire(MAX_CONCURRENT, REBUILD_WAIT.toMillis(), TimeUnit.MILLISECONDS)) {
      return;
    }
    try {
      Saved saved = save.get();
      int last = Math.max(saved.lastNumber(), knownNumber(target));
      queueRepository.load(target, last, saved.numbers());
      log.info("행사의 접수를 준비했습니다: {} (마지막 순번 {})", target.id(), last);
    } finally {
      permits.release(MAX_CONCURRENT);
    }
  }

  /** 아직 DB에 쓰지 않은 신청. Redis를 읽지 못하면 null이다 */
  public List<Applied> findPending(UUID targetId) {
    try {
      return queueRepository.findPending(targetId, BATCH_SIZE);
    } catch (DataAccessException e) {
      pause(e);
      return null;
    }
  }

  // 지우지 못하고 남은 것은 다음에 다시 써도 그대로다
  public void removePending(UUID targetId, List<Applied> applied) {
    try {
      queueRepository.removePending(targetId, applied);
    } catch (DataAccessException e) {
      pause(e);
    }
  }

  public void retain(Set<UUID> targetIds) {
    knownNumbers.keySet().retainAll(targetIds);
  }

  private Ticket take(EntryTarget target, UUID memberId, Instant now) {
    try {
      return queueRepository.apply(target, memberId, knownNumber(target), now);
    } catch (DataAccessException e) {
      pause(e);
      throw new CustomException(ErrorCode.ENTRY_PAUSED);
    }
  }

  private int knownNumber(EntryTarget target) {
    return Math.max(knownNumbers.getOrDefault(target.id(), 0), target.lastNumber());
  }

  private void pause(DataAccessException e) {
    if (!Instant.now().isBefore(pausedUntil)) {
      log.warn("Redis를 쓰지 못해 행사 접수를 잠시 멈춥니다: {}", e.getMessage());
    }
    pausedUntil = Instant.now().plus(RETRY_DELAY);
  }
}
