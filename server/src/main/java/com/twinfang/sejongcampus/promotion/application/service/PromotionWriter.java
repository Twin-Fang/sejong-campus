package com.twinfang.sejongcampus.promotion.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.event.application.service.EntryMethods;
import com.twinfang.sejongcampus.promotion.application.dto.request.ReceiverRequest;
import com.twinfang.sejongcampus.promotion.application.dto.request.RedrawRequest;
import com.twinfang.sejongcampus.promotion.core.Prize;
import com.twinfang.sejongcampus.promotion.core.PrizeDelivery;
import com.twinfang.sejongcampus.promotion.core.Promotion;
import com.twinfang.sejongcampus.promotion.core.PromotionKind;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.GifticonRepository;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionEntryRepository;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionRepository.OpeningRow;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionRepository;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository.NumberRow;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository.WinnerRow;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 경품을 받을 학생을 정한다. 모두 이벤트를 잠그고 해서 서버 두 대가 함께 켜져 있어도 겹치지 않는다 */
@Slf4j
@Component
@RequiredArgsConstructor
@Transactional
class PromotionWriter {

  private final PromotionRepository promotionRepository;
  private final PromotionEntryRepository entryRepository;
  private final PromotionWinnerRepository winnerRepository;
  private final GifticonRepository gifticonRepository;
  private final EntryMethods entryMethods;
  private final PrizeSecrets prizeSecrets;
  private final PromotionNotices notices;

  /** 선착순으로 누른 학생에게 경품을 하나 준다. 같은 학생이 다시 부르면 받은 것을 그대로 준다. 줄 것이 없으면 비어 있다 */
  Optional<WinnerRow> give(UUID promotionId, UUID memberId, int number, Instant pressedAt) {
    Promotion promotion = promotionRepository.lock(promotionId);
    Optional<WinnerRow> mine = winnerRepository.findMine(promotionId, memberId);
    if (mine.isPresent() || number > promotion.stock()) {
      return mine;
    }
    List<Integer> taken = winnerRepository.findNumbers(promotionId).stream().map(NumberRow::number).toList();
    // Redis가 옛 상태로 돌아간 순간에는 번호가 겹칠 수 있다. 먼저 받은 학생은 그대로 두고 뒤 번호를 준다
    int given = taken.contains(number) ? taken.getLast() + 1 : number;
    if (given > promotion.stock()) {
      return Optional.empty();
    }
    Prize prize = findPrize(promotion, given);
    UUID gifticonId = prize.delivery() == PrizeDelivery.GIFTICON ? gifticonRepository.findFree(prize.id()).orElseThrow() : null;
    if (!winnerRepository.create(promotionId, prize.id(), memberId, given, gifticonId, promotion.claimBy(), pressedAt)) {
      return Optional.empty();
    }
    if (taken.size() + 1 == promotion.stock()) {
      promotionRepository.markSoldOut(promotionId, pressedAt);
    }
    return winnerRepository.findMine(promotionId, memberId);
  }

  /** 누른 학생 수를 적는다. 줄 수 있는 수를 넘겼으면 모두 나간 것이다 */
  void closeUpTo(UUID promotionId, int number, Instant pressedAt) {
    Promotion promotion = promotionRepository.lock(promotionId);
    promotionRepository.raiseApplicantCount(promotionId, number);
    if (number >= promotion.stock()) {
      promotionRepository.markSoldOut(promotionId, pressedAt);
    }
  }

  /** 발표할 때가 된 추첨을 뽑는다. 한 번 뽑은 것은 다시 뽑지 않는다 */
  void draw(UUID promotionId) {
    Promotion promotion = promotionRepository.lock(promotionId);
    if (promotion.kind() != PromotionKind.RAFFLE || promotion.drawnAt() != null || promotion.stoppedAt() != null
        || Instant.now().isBefore(promotion.announceAt())) {
      return;
    }
    List<UUID> candidates = shuffle(entryRepository.findCandidates(promotionId));
    List<Prize> prizes = promotionRepository.findPrizes(List.of(promotionId));
    int next = 0;
    for (Prize prize : prizes) {
      List<UUID> winners = candidates.subList(next, Math.min(candidates.size(), next + prize.quantity()));
      for (UUID memberId : winners) {
        next++;
        winnerRepository.create(promotionId, prize.id(), memberId, next, null, promotion.claimBy(), Instant.now());
      }
      notices.notifyWon(promotion, prize.name(), promotion.claimBy(), winners);
    }
    notices.notifyLost(promotion, candidates.subList(next, candidates.size()));
    promotionRepository.markDrawn(promotionId, candidates.size());
    promotionRepository.addDraw(promotionId, null, next, candidates.size(), null, null);
    log.info("이벤트의 당첨자를 뽑았습니다: {} ({}명 가운데 {}명)", promotionId, candidates.size(), next);
  }

  /** 아직 받지 않은 당첨을 취소하고 남은 응모자 가운데 한 명을 뽑는다. 누구를 뽑을지는 고를 수 없다 */
  WinnerRow redraw(UUID promotionId, UUID winnerId, RedrawRequest request, String adminName) {
    Promotion promotion = promotionRepository.lock(promotionId);
    WinnerRow winner = winnerRepository.find(promotionId, winnerId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (promotion.kind() != PromotionKind.RAFFLE || winner.canceledAt() != null || winner.claimedAt() != null) {
      throw new CustomException(ErrorCode.PROMOTION_NOT_REDRAWABLE);
    }
    if (!request.claimBy().isAfter(Instant.now())) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "받는 기한은 지금보다 뒤로 골라 주세요.");
    }
    List<UUID> candidates = shuffle(entryRepository.findCandidates(promotionId));
    if (candidates.isEmpty()) {
      throw new CustomException(ErrorCode.PROMOTION_NO_CANDIDATE);
    }
    UUID picked = candidates.getFirst();
    winnerRepository.cancel(winnerId);
    int number = winnerRepository.findNumbers(promotionId).getLast().number() + 1;
    winnerRepository.create(promotionId, winner.prizeId(), picked, number, null, request.claimBy(), Instant.now());
    promotionRepository.addDraw(promotionId, winner.prizeName(), 1, candidates.size(), request.reason().strip(), adminName);
    if (winner.memberId() != null) {
      notices.notifyCanceled(promotion, winner.memberId(), winner.prizeName());
    }
    notices.notifyWon(promotion, winner.prizeName(), request.claimBy(), List.of(picked));
    return winner;
  }

  /** 추첨에서 뽑힌 학생에게 올려 둔 기프티콘을 하나 준다. 다시 불러도 같은 것이다 */
  void claimGifticon(UUID promotionId, UUID memberId) {
    promotionRepository.lock(promotionId);
    WinnerRow winner = findClaimable(promotionId, memberId, PrizeDelivery.GIFTICON);
    if (winner.gifticonId() == null) {
      requireInTime(winner);
      winnerRepository.claim(winner.id(),
          gifticonRepository.findFree(winner.prizeId()).orElseThrow(() -> new CustomException(ErrorCode.PROMOTION_PRIZE_PREPARING)));
    }
  }

  /** 실물 경품을 보낼 곳을 적는다. 보내기 전까지 고칠 수 있다 */
  void saveReceiver(UUID promotionId, UUID memberId, ReceiverRequest receiver) {
    promotionRepository.lock(promotionId);
    WinnerRow winner = findClaimable(promotionId, memberId, PrizeDelivery.SHIPPING);
    if (winner.sentAt() != null) {
      throw new CustomException(ErrorCode.PROMOTION_ALREADY_SENT);
    }
    requireInTime(winner);
    winnerRepository.saveReceiver(winner.id(), memberId, prizeSecrets.encryptReceiver(winner.id(), receiver));
    winnerRepository.claim(winner.id(), null);
  }

  /** 보냈다고 적고 받을 곳을 바로 지운다 */
  WinnerRow markSent(UUID promotionId, UUID winnerId) {
    Promotion promotion = promotionRepository.lock(promotionId);
    WinnerRow winner = winnerRepository.find(promotionId, winnerId)
        .filter(it -> it.sentAt() == null && winnerRepository.findReceiver(winnerId).isPresent())
        .orElseThrow(() -> new CustomException(ErrorCode.PROMOTION_NOT_SENDABLE));
    winnerRepository.markSent(winnerId);
    notices.notifySent(promotion, winner.memberId(), winner.prizeName());
    return winner;
  }

  private WinnerRow findClaimable(UUID promotionId, UUID memberId, PrizeDelivery delivery) {
    return winnerRepository.findMine(promotionId, memberId)
        .filter(it -> it.canceledAt() == null && it.delivery() == delivery)
        .orElseThrow(() -> new CustomException(ErrorCode.PROMOTION_NOT_WON));
  }

  private void requireInTime(WinnerRow winner) {
    if (!Instant.now().isBefore(winner.claimBy())) {
      throw new CustomException(ErrorCode.PROMOTION_CLAIM_ENDED);
    }
  }

  /** 여는 때가 가까워졌다고 알린다 */
  void alarm(OpeningRow event, boolean late) {
    List<UUID> receivers = promotionRepository.takeAlarms(event.id());
    if (!late) {
      notices.notifyOpening(event, receivers);
    }
  }

  // SecureRandom으로 섞는 행사 신청의 추첨을 그대로 쓴다
  private List<UUID> shuffle(List<UUID> candidates) {
    return entryMethods.get("LOTTERY").arrange(candidates);
  }

  // 앞에 적은 경품부터 나간다
  private Prize findPrize(Promotion promotion, int number) {
    int last = 0;
    for (Prize prize : promotionRepository.findPrizes(List.of(promotion.id()))) {
      last += prize.available(promotion.kind());
      if (number <= last) {
        return prize;
      }
    }
    throw new IllegalStateException("순서에 맞는 경품이 없습니다: " + promotion.id());
  }
}
