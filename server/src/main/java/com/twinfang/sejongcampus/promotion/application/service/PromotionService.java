package com.twinfang.sejongcampus.promotion.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.mission.application.service.MissionService.ListedEvent;
import com.twinfang.sejongcampus.mission.application.service.MissionService;
import com.twinfang.sejongcampus.mission.core.MissionEvent;
import com.twinfang.sejongcampus.mission.core.MissionState;
import com.twinfang.sejongcampus.promotion.application.dto.response.CreditEventResponse;
import com.twinfang.sejongcampus.promotion.application.dto.response.MyPromotionResponse;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionEntryResponse.EntryResult;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionEntryResponse;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionPrizeResponse;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionResponse;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionResultResponse.PrizeWinners;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionResultResponse.Redraw;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionResultResponse.Winner;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionResultResponse;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionSummaryResponse;
import com.twinfang.sejongcampus.promotion.application.dto.response.PromotionsResponse;
import com.twinfang.sejongcampus.promotion.core.Prize;
import com.twinfang.sejongcampus.promotion.core.Promotion;
import com.twinfang.sejongcampus.promotion.core.PromotionCondition;
import com.twinfang.sejongcampus.promotion.core.PromotionKind;
import com.twinfang.sejongcampus.promotion.core.PromotionStage;
import com.twinfang.sejongcampus.promotion.core.WinnerName;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionEntryRepository;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionRepository;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository.NameRow;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository.WinnerRow;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository;
import java.time.Duration;
import java.time.Instant;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 학생이 보는 이벤트와 나의 참여. 선착순을 누르는 일은 PromotionDesk가 받는다 */
@Service
@RequiredArgsConstructor
public class PromotionService {

  // 끝난 이벤트는 이만큼 목록에 둔다
  private static final Duration ENDED_VISIBLE = Duration.ofDays(90);

  private final PromotionRepository promotionRepository;
  private final PromotionEntryRepository entryRepository;
  private final PromotionWinnerRepository winnerRepository;
  private final PromotionDesk desk;
  private final MissionService missionService;
  private final FileService fileService;

  @Transactional(readOnly = true)
  public PromotionsResponse getPromotions(UUID memberId) {
    Instant now = Instant.now();
    List<Promotion> promotions = promotionRepository.findEndingAfter(now.minus(ENDED_VISIBLE));
    List<UUID> ids = promotions.stream().map(Promotion::id).toList();
    Map<UUID, List<Prize>> prizes = promotionRepository.findPrizes(ids).stream().collect(Collectors.groupingBy(Prize::promotionId));
    Map<UUID, String> images = findImages(ids);
    Map<UUID, Instant> entries = entryRepository.findMine(memberId);
    Map<UUID, WinnerRow> winners = winnerRepository.findMine(memberId);
    Set<UUID> alarms = promotionRepository.findAlarms(memberId);
    Stream<PromotionSummaryResponse> prizeEvents = promotions.stream()
        // 멈춘 이벤트는 참여한 학생에게만 보인다
        .filter(it -> it.stoppedAt() == null || entries.containsKey(it.id()) || winners.containsKey(it.id()))
        .map(it -> new PromotionSummaryResponse(it.id(), it.kind(), it.title(), it.description(), images.get(it.id()), it.stage(now),
            it.stoppedAt() != null, it.soldOut(now), it.startsAt(), it.endsAt(), it.announceAt(), it.drawnAt(), alarms.contains(it.id()),
            toPrizes(prizes.getOrDefault(it.id(), List.of()), it.kind()), null,
            MyPromotionResponse.of(it, entries.get(it.id()), winners.get(it.id()), now)));
    Stream<PromotionSummaryResponse> creditEvents = missionService.getListedEvents(memberId, now.minus(ENDED_VISIBLE)).stream()
        .map(it -> new PromotionSummaryResponse(it.event().id(), PromotionKind.CREDIT, it.event().title(), it.event().description(), null,
            toStage(it, now), false, it.state() == MissionState.SOLD_OUT, it.event().startsAt(), it.event().endsAt(), null, null,
            alarms.contains(it.event().id()), List.of(), toCredit(it), null));
    return new PromotionsResponse(now, Stream.concat(prizeEvents, creditEvents)
        .sorted(Comparator.comparing(PromotionSummaryResponse::endsAt).thenComparing(PromotionSummaryResponse::id)).toList());
  }

  @Transactional(readOnly = true)
  public PromotionResponse getPromotion(UUID id, UUID memberId) {
    Instant now = Instant.now();
    Promotion promotion = promotionRepository.find(id).orElse(null);
    boolean alarm = promotionRepository.findAlarms(memberId).contains(id);
    if (promotion == null) {
      return getCreditEvent(id, memberId, alarm, now);
    }
    PromotionStage stage = promotion.stage(now);
    boolean conditionMet = entryRepository.isMet(promotion.condition(), memberId, promotion.conditionSince());
    if (promotion.kind() == PromotionKind.FIRST_COME && conditionMet && stage != PromotionStage.ENDED) {
      desk.saveAccess(promotion, memberId);
    }
    List<Prize> prizes = promotionRepository.findPrizes(List.of(id));
    MyPromotionResponse mine = MyPromotionResponse.of(promotion, entryRepository.findMine(memberId).get(id),
        winnerRepository.findMine(id, memberId).orElse(null), now);
    return new PromotionResponse(now, id, promotion.kind(), promotion.title(), promotion.description(), findImages(List.of(id)).get(id), stage,
        promotion.stoppedAt() != null, promotion.soldOut(now), promotion.startsAt(), promotion.endsAt(), promotion.announceAt(),
        promotion.claimBy(), promotion.condition(), promotion.conditionSince(), conditionMet, alarm, toPrizes(prizes, promotion.kind()), mine,
        toResult(promotion, prizes, memberId, stage), null);
  }

  /** 추첨에 응모한다. 이미 응모했으면 그대로 둔다 */
  @Transactional
  public PromotionEntryResponse apply(UUID id, UUID memberId) {
    Promotion promotion = requireOpen(promotionRepository.lockShared(id));
    if (!entryRepository.isMet(promotion.condition(), memberId, promotion.conditionSince())) {
      throw new CustomException(ErrorCode.PROMOTION_CONDITION);
    }
    entryRepository.create(id, memberId);
    return new PromotionEntryResponse(Instant.now(), EntryResult.APPLIED, null);
  }

  @Transactional
  public void cancelEntry(UUID id, UUID memberId) {
    requireOpen(promotionRepository.lockShared(id));
    entryRepository.delete(id, memberId);
  }

  @Transactional
  public void addAlarm(UUID id, UUID memberId) {
    Instant startsAt = promotionRepository.find(id).filter(it -> it.stoppedAt() == null).map(Promotion::startsAt)
        .or(() -> missionService.findEvent(id).filter(MissionEvent::enabled).map(MissionEvent::startsAt))
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (!Instant.now().isBefore(startsAt.minus(PromotionKeeper.ALARM_BEFORE))) {
      throw new CustomException(ErrorCode.PROMOTION_ALARM_CLOSED);
    }
    promotionRepository.addAlarm(id, memberId);
  }

  public void removeAlarm(UUID id, UUID memberId) {
    promotionRepository.removeAlarm(id, memberId);
  }

  private Promotion requireOpen(Promotion promotion) {
    Instant now = Instant.now();
    if (promotion.kind() != PromotionKind.RAFFLE) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    if (!promotion.started(now)) {
      throw new CustomException(ErrorCode.PROMOTION_NOT_OPEN);
    }
    if (promotion.stoppedAt() != null || !now.isBefore(promotion.endsAt())) {
      throw new CustomException(ErrorCode.PROMOTION_CLOSED);
    }
    return promotion;
  }

  private PromotionResponse getCreditEvent(UUID id, UUID memberId, boolean alarm, Instant now) {
    ListedEvent listed = missionService.getListedEvents(memberId, now.minus(ENDED_VISIBLE)).stream()
        .filter(it -> it.event().id().equals(id)).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    MissionEvent event = listed.event();
    return new PromotionResponse(now, id, PromotionKind.CREDIT, event.title(), event.description(), null, toStage(listed, now), false,
        listed.state() == MissionState.SOLD_OUT, event.startsAt(), event.endsAt(), null, null, PromotionCondition.NONE, event.startsAt(), true,
        alarm, List.of(), null, null, toCredit(listed));
  }

  // 추첨은 발표한 뒤에, 선착순은 끝난 뒤에 보인다
  private PromotionResultResponse toResult(Promotion promotion, List<Prize> prizes, UUID memberId, PromotionStage stage) {
    boolean raffle = promotion.kind() == PromotionKind.RAFFLE;
    if (raffle ? promotion.drawnAt() == null : stage != PromotionStage.ENDED || !promotion.started(Instant.now())) {
      return null;
    }
    Map<UUID, List<Winner>> winners = winnerRepository.findNames(promotion.id()).stream().collect(Collectors.groupingBy(NameRow::prizeId,
        Collectors.mapping(it -> new Winner(WinnerName.of(it.studentId(), it.major(), it.name()), it.memberId().equals(memberId)),
            Collectors.toList())));
    return new PromotionResultResponse(raffle ? promotion.drawnAt() : promotion.soldOutAt(), promotion.applicantCount(),
        prizes.stream().map(it -> new PrizeWinners(it.name(), winners.getOrDefault(it.id(), List.of()))).toList(),
        promotionRepository.findDraws(promotion.id()).stream().filter(it -> it.reason() != null)
            .map(it -> new Redraw(it.prizeName(), it.winnerCount(), it.reason(), it.drawnAt())).toList());
  }

  private Map<UUID, String> findImages(List<UUID> ids) {
    return fileService.findByTargets(FilePurpose.PROMOTION_IMAGE, ids).entrySet().stream()
        .collect(Collectors.toMap(Map.Entry::getKey, it -> it.getValue().getFirst().url()));
  }

  private List<PromotionPrizeResponse> toPrizes(List<Prize> prizes, PromotionKind kind) {
    return prizes.stream().map(it -> PromotionPrizeResponse.of(it, kind)).toList();
  }

  private PromotionStage toStage(ListedEvent listed, Instant now) {
    if (now.isBefore(listed.event().startsAt())) {
      return PromotionStage.SOON;
    }
    return listed.event().isOpen(now) && listed.state() != MissionState.SOLD_OUT ? PromotionStage.NOW : PromotionStage.ENDED;
  }

  private CreditEventResponse toCredit(ListedEvent listed) {
    MissionEvent event = listed.event();
    return new CreditEventResponse(event.reward(), event.claimLimit(), event.method(), event.url(), listed.state());
  }
}
