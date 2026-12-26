package com.twinfang.sejongcampus.promotion.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.event.core.Eligibility;
import com.twinfang.sejongcampus.event.application.service.EntryGate.Saved;
import com.twinfang.sejongcampus.event.application.service.EntryGate;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryQueueRepository.Applied;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryQueueRepository.Outcome;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryQueueRepository;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionEntryResponse.EntryResult;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionEntryResponse;
import com.twinfang.sejongcampus.promotion.core.Promotion;
import com.twinfang.sejongcampus.promotion.core.PromotionKind;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionRepository;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository.NumberRow;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository.WinnerRow;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository;
import java.time.Duration;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.Semaphore;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.stereotype.Component;

/**
 * 선착순을 받는 곳. 순번은 행사 신청과 같은 Redis 처리(EntryGate)로 받고, 줄 수 있는 순번에 든 학생만 DB에 쓴다.
 * 그 밖의 학생은 DB를 읽지 않고 바로 답한다
 */
@Component
public class PromotionDesk {

  private static final Duration KEEP_AFTER_CLOSE = Duration.ofDays(1);
  // 받은 학생을 차례로 쓰는 동안 다른 기능이 쓸 DB 연결을 남긴다
  private static final int MAX_WRITES = 4;

  private final PromotionRepository promotionRepository;
  private final PromotionWinnerRepository winnerRepository;
  private final PromotionWriter writer;
  private final EntryGate gate;
  private final Semaphore writes = new Semaphore(MAX_WRITES);
  // 처음 읽기 전에는 null이다
  private volatile Map<UUID, Promotion> promotions;

  PromotionDesk(PromotionRepository promotionRepository, PromotionWinnerRepository winnerRepository, PromotionWriter writer,
      EntryQueueRepository queueRepository) {
    this.promotionRepository = promotionRepository;
    this.winnerRepository = winnerRepository;
    this.writer = writer;
    this.gate = new EntryGate(queueRepository);
  }

  /** 같은 학생이 다시 누르면 전에 받은 결과를 준다 */
  public PromotionEntryResponse press(UUID promotionId, UUID memberId) {
    gate.press(memberId);
    Instant now = Instant.now();
    Promotion promotion = requireOpen(promotionId, now);
    return gate.apply(promotion, memberId, now, ticket -> {
      if (ticket.outcome() != Outcome.ACCEPTED) {
        throw new CustomException(ErrorCode.PROMOTION_CHECK_REQUIRED);
      }
      if (ticket.number() > promotion.stock()) {
        return new PromotionEntryResponse(now, EntryResult.SOLD_OUT, null);
      }
      return give(promotionId, memberId, ticket.number(), now)
          .map(winner -> new PromotionEntryResponse(now, EntryResult.WON, winner.number()))
          .orElseGet(() -> new PromotionEntryResponse(now, EntryResult.SOLD_OUT, null));
    });
  }

  /** 누를 때 DB를 읽지 않도록, 화면을 열 때 조건을 채운 것을 확인해 둔다 */
  void saveAccess(Promotion promotion, UUID memberId) {
    gate.saveAccess(promotion, memberId, Eligibility.OK);
  }

  /** 이벤트를 올리거나 고친 뒤에도 부른다 */
  public synchronized void refresh() {
    promotions = promotionRepository.findEndingAfter(Instant.now().minus(KEEP_AFTER_CLOSE)).stream()
        .filter(it -> it.kind() == PromotionKind.FIRST_COME)
        .collect(Collectors.toUnmodifiableMap(Promotion::id, Function.identity()));
    gate.retain(promotions.keySet());
  }

  Collection<Promotion> getPromotions() {
    return promotions.values();
  }

  void forgetPresses() {
    gate.forgetPresses();
  }

  void prepare(Promotion promotion) throws InterruptedException {
    gate.prepare(promotion, () -> {
      save(promotion);
      List<NumberRow> numbers = winnerRepository.findNumbers(promotion.id());
      return new Saved(numbers.isEmpty() ? 0 : numbers.getLast().number(), numbers.stream().filter(it -> it.memberId() != null)
          .collect(Collectors.toMap(NumberRow::memberId, NumberRow::number)));
    });
  }

  /** 순번을 받았지만 쓰지 못한 학생이 있으면 마저 쓰고, 누른 학생 수를 적는다 */
  void save(Promotion promotion) {
    while (true) {
      List<Applied> pending = gate.findPending(promotion.id());
      if (pending == null || pending.isEmpty()) {
        return;
      }
      pending.stream().filter(it -> it.number() <= promotion.stock())
          .forEach(it -> writer.give(promotion.id(), it.memberId(), it.number(), it.appliedAt()));
      Applied last = pending.getLast();
      writer.closeUpTo(promotion.id(), last.number(), last.appliedAt());
      gate.removePending(promotion.id(), pending);
      if (pending.size() < EntryGate.BATCH_SIZE) {
        return;
      }
    }
  }

  private Optional<WinnerRow> give(UUID promotionId, UUID memberId, int number, Instant now) {
    writes.acquireUninterruptibly();
    try {
      return writer.give(promotionId, memberId, number, now);
    } finally {
      writes.release();
    }
  }

  private Promotion requireOpen(UUID promotionId, Instant now) {
    Map<UUID, Promotion> current = promotions;
    if (current == null) {
      throw new CustomException(ErrorCode.ENTRY_PAUSED);
    }
    Promotion promotion = current.get(promotionId);
    if (promotion == null) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    if (promotion.stoppedAt() != null || !now.isBefore(promotion.endsAt())) {
      throw new CustomException(ErrorCode.PROMOTION_CLOSED);
    }
    if (!promotion.started(now)) {
      throw new CustomException(ErrorCode.PROMOTION_NOT_OPEN);
    }
    return promotion;
  }
}
