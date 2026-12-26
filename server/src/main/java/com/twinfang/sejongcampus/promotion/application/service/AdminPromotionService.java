package com.twinfang.sejongcampus.promotion.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.club.application.service.ClubTimes;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.mission.core.MissionEvent;
import com.twinfang.sejongcampus.mission.infrastructure.repository.MissionEventRepository;
import com.twinfang.sejongcampus.promotion.application.dto.request.PromotionRequest.PrizeRequest;
import com.twinfang.sejongcampus.promotion.application.dto.request.PromotionRequest;
import com.twinfang.sejongcampus.promotion.application.dto.request.ReceiverRequest;
import com.twinfang.sejongcampus.promotion.application.dto.request.RedrawRequest;
import com.twinfang.sejongcampus.promotion.application.dto.response.AdminPromotionResponse;
import com.twinfang.sejongcampus.promotion.application.dto.response.AdminPromotionSummaryResponse;
import com.twinfang.sejongcampus.promotion.core.Prize;
import com.twinfang.sejongcampus.promotion.core.PrizeDelivery;
import com.twinfang.sejongcampus.promotion.core.Promotion;
import com.twinfang.sejongcampus.promotion.core.PromotionKind;
import com.twinfang.sejongcampus.promotion.core.PromotionStage;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.GifticonRepository;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionEntryRepository.ApplicantRow;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionEntryRepository;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionRepository.PromotionValues;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionRepository;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository.WinnerRow;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository;
import java.time.Duration;
import java.time.Instant;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

/** 관리자의 이벤트. 당첨자를 고르는 일은 여기에도 없고 서버만 한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminPromotionService {

  // 여는 순간에 줄 수 있는 수가 서버마다 달라지지 않게, 선착순은 열리기 조금 전부터 고치지 못한다
  private static final Duration FREEZE_BEFORE = Duration.ofSeconds(15);

  private final PromotionRepository promotionRepository;
  private final PromotionEntryRepository entryRepository;
  private final PromotionWinnerRepository winnerRepository;
  private final GifticonRepository gifticonRepository;
  private final PromotionWriter writer;
  private final PrizeSecrets prizeSecrets;
  private final MissionEventRepository missionEventRepository;
  private final FileService fileService;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public List<AdminPromotionSummaryResponse> getPromotions() {
    Instant now = Instant.now();
    List<Promotion> promotions = promotionRepository.findAll();
    Map<UUID, List<Prize>> prizes = promotionRepository.findPrizes(promotions.stream().map(Promotion::id).toList()).stream()
        .collect(Collectors.groupingBy(Prize::promotionId));
    Map<UUID, Integer> entries = entryRepository.count();
    Map<UUID, Integer> alarms = promotionRepository.countAlarms();
    Stream<AdminPromotionSummaryResponse> prizeEvents = promotions.stream().map(it -> new AdminPromotionSummaryResponse(it.id(), it.kind(),
        it.title(), it.startsAt(), it.endsAt(), it.stage(now), it.stoppedAt() != null, it.soldOut(now), it.drawnAt() != null,
        it.kind() == PromotionKind.RAFFLE && it.drawnAt() == null ? entries.getOrDefault(it.id(), 0) : it.applicantCount(), it.stock(),
        alarms.getOrDefault(it.id(), 0), prizes.getOrDefault(it.id(), List.of()).stream().mapToInt(this::countMissing).sum(), null));
    Stream<AdminPromotionSummaryResponse> creditEvents = missionEventRepository.findAll().stream().map(it -> {
      MissionEvent event = it.event();
      boolean soldOut = it.participants() >= event.claimLimit();
      return new AdminPromotionSummaryResponse(event.id(), PromotionKind.CREDIT, event.title(), event.startsAt(), event.endsAt(),
          !event.enabled() || soldOut || !now.isBefore(event.endsAt()) ? PromotionStage.ENDED
              : now.isBefore(event.startsAt()) ? PromotionStage.SOON : PromotionStage.NOW,
          !event.enabled(), soldOut, false, it.participants(), event.claimLimit(), alarms.getOrDefault(event.id(), 0), 0, event);
    });
    return Stream.concat(prizeEvents, creditEvents)
        .sorted(Comparator.comparing(AdminPromotionSummaryResponse::startsAt).reversed()).toList();
  }

  @Transactional(readOnly = true)
  public AdminPromotionResponse getPromotion(UUID id) {
    Promotion promotion = promotionRepository.find(id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    String imageUrl = fileService.findByTargets(FilePurpose.PROMOTION_IMAGE, List.of(id)).getOrDefault(id, List.of()).stream()
        .findFirst().map(FileResponse::url).orElse(null);
    int participants = promotion.kind() == PromotionKind.RAFFLE && promotion.drawnAt() == null
        ? entryRepository.count().getOrDefault(id, 0) : promotion.applicantCount();
    return new AdminPromotionResponse(promotion, promotion.stage(Instant.now()), imageUrl, participants, promotionRepository.countAlarms().getOrDefault(id, 0),
        promotionRepository.findPrizes(List.of(id)), gifticonRepository.findForAdmin(id), winnerRepository.findPeople(id),
        promotionRepository.findDraws(id));
  }

  @Transactional(readOnly = true)
  public Page<ApplicantRow> getApplicants(UUID id, int page, int size) {
    return entryRepository.findApplicants(id, PageRequest.of(page, size));
  }

  public UUID create(PromotionRequest request, String admin) {
    PromotionValues values = toValues(request);
    if (!values.startsAt().isAfter(Instant.now())) {
      throw invalid("시작하는 때는 지금보다 뒤로 골라 주세요.");
    }
    UUID id = promotionRepository.create(values, admin);
    for (int i = 0; i < request.prizes().size(); i++) {
      promotionRepository.createPrize(toPrize(id, request.prizes().get(i)), i);
    }
    record(admin, AdminActionType.PROMOTION_CREATE, values.title());
    return id;
  }

  public void update(UUID id, PromotionRequest request, String admin) {
    Promotion saved = promotionRepository.lock(id);
    PromotionValues values = toValues(request);
    requireChangeable(saved, values);
    updatePrizes(saved, request.prizes());
    promotionRepository.update(id, values);
    winnerRepository.changeClaimBy(id, saved.claimBy(), values.claimBy());
    record(admin, AdminActionType.PROMOTION_UPDATE, values.title());
  }

  public void setStopped(UUID id, boolean stopped, String admin) {
    Promotion promotion = promotionRepository.lock(id);
    promotionRepository.setStopped(id, stopped);
    record(admin, stopped ? AdminActionType.PROMOTION_STOP : AdminActionType.PROMOTION_RESUME, promotion.title());
  }

  public void changeImage(UUID id, MultipartFile image, String admin) {
    Promotion promotion = promotionRepository.lock(id);
    fileService.deleteAll(FilePurpose.PROMOTION_IMAGE, id, false);
    fileService.saveByAdmin(FilePurpose.PROMOTION_IMAGE, id, image);
    record(admin, AdminActionType.PROMOTION_UPDATE, promotion.title());
  }

  public void addCodes(UUID id, UUID prizeId, List<String> codes, String admin) {
    Promotion promotion = lockForGifticons(id, prizeId);
    Set<String> known = gifticonRepository.findAll(id).stream().filter(it -> it.codeEncrypted() != null)
        .map(it -> normalize(prizeSecrets.decryptCode(it.id(), it.codeEncrypted()))).collect(Collectors.toCollection(HashSet::new));
    for (String code : codes) {
      if (!known.add(normalize(code))) {
        throw new CustomException(ErrorCode.PROMOTION_GIFTICON_DUPLICATED);
      }
      UUID gifticonId = gifticonRepository.create(prizeId);
      String letters = normalize(code);
      gifticonRepository.setCode(gifticonId, prizeSecrets.encryptCode(gifticonId, code.strip()), letters.substring(letters.length() - 4));
    }
    record(admin, AdminActionType.PROMOTION_GIFTICON_ADD, promotion.title() + " · 번호 " + codes.size() + "개");
  }

  public void addImage(UUID id, UUID prizeId, MultipartFile image, String admin) {
    Promotion promotion = lockForGifticons(id, prizeId);
    UUID gifticonId = gifticonRepository.create(prizeId);
    fileService.saveByAdmin(FilePurpose.GIFTICON_IMAGE, gifticonId, image);
    if (gifticonRepository.hasSameImage(id, gifticonId)) {
      throw new CustomException(ErrorCode.PROMOTION_GIFTICON_DUPLICATED);
    }
    record(admin, AdminActionType.PROMOTION_GIFTICON_ADD, promotion.title() + " · 이미지 1개");
  }

  public void removeGifticon(UUID id, UUID gifticonId, String admin) {
    Promotion promotion = promotionRepository.lock(id);
    requireNotFrozen(promotion);
    if (!gifticonRepository.delete(id, gifticonId)) {
      throw new CustomException(ErrorCode.PROMOTION_GIFTICON_GIVEN);
    }
    fileService.deleteAll(FilePurpose.GIFTICON_IMAGE, gifticonId, false);
    record(admin, AdminActionType.PROMOTION_GIFTICON_REMOVE, promotion.title());
  }

  public void redraw(UUID id, UUID winnerId, RedrawRequest request, String admin) {
    WinnerRow canceled = writer.redraw(id, winnerId, request, admin);
    record(admin, AdminActionType.PROMOTION_REDRAW, promotionRepository.find(id).orElseThrow().title() + " · " + canceled.prizeName()
        + " · " + request.reason().strip());
  }

  /** 받을 곳을 본 것도 기록에 남긴다 */
  public ReceiverRequest getReceiver(UUID id, UUID winnerId, String admin) {
    WinnerRow winner = winnerRepository.find(id, winnerId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    String encrypted = winnerRepository.findReceiver(winnerId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    record(admin, AdminActionType.PROMOTION_RECEIVER_VIEW, promotionRepository.find(id).orElseThrow().title() + " · " + winner.prizeName());
    return prizeSecrets.decryptReceiver(winnerId, encrypted);
  }

  public void markSent(UUID id, UUID winnerId, String admin) {
    WinnerRow winner = writer.markSent(id, winnerId);
    record(admin, AdminActionType.PROMOTION_SENT, promotionRepository.find(id).orElseThrow().title() + " · " + winner.prizeName());
  }

  // 참여한 학생에게 알린 것이 뒤에서 바뀌지 않게 한다
  private void requireChangeable(Promotion saved, PromotionValues values) {
    Instant now = Instant.now();
    if (saved.kind() != values.kind()) {
      throw invalid("주는 방법은 바꿀 수 없어요. 이벤트를 새로 만들어 주세요.");
    }
    boolean started = isFrozen(saved);
    if (!started && !values.startsAt().isAfter(now)) {
      throw invalid("시작하는 때는 지금보다 뒤로 골라 주세요.");
    }
    if (started && (!ClubTimes.isSame(saved.startsAt(), values.startsAt()) || saved.condition() != values.condition())) {
      throw invalid("이미 열린 이벤트예요. 시작하는 때와 조건은 그대로 두고 고쳐 주세요.");
    }
    boolean ended = !now.isBefore(saved.endsAt()) || saved.soldOut(now);
    if (ended && !ClubTimes.isSame(saved.endsAt(), values.endsAt())) {
      throw invalid("이미 끝난 이벤트예요. 끝나는 때는 그대로 두고 고쳐 주세요.");
    }
    if (!ended && started && !values.endsAt().isAfter(now)) {
      throw invalid("끝나는 때는 지금보다 뒤로 골라 주세요. 바로 끝내려면 멈추기를 눌러 주세요.");
    }
    if (saved.drawnAt() != null && !ClubTimes.isSame(saved.announceAt(), values.announceAt())) {
      throw invalid("이미 발표했어요. 발표하는 때는 그대로 두고 고쳐 주세요.");
    }
    if (started && values.claimBy().isBefore(saved.claimBy())) {
      throw invalid("받는 기한은 늘릴 수만 있어요.");
    }
  }

  private void updatePrizes(Promotion saved, List<PrizeRequest> requests) {
    Map<UUID, Prize> prizes = promotionRepository.findPrizes(List.of(saved.id())).stream()
        .collect(Collectors.toMap(Prize::id, Function.identity()));
    Set<UUID> kept = requests.stream().map(PrizeRequest::id).filter(Objects::nonNull).collect(Collectors.toSet());
    if (!prizes.keySet().containsAll(kept)) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    boolean started = isFrozen(saved);
    boolean fixed = started && (saved.kind() == PromotionKind.FIRST_COME || saved.drawnAt() != null);
    if (fixed && (requests.size() != prizes.size() || kept.size() != prizes.size())) {
      throw invalid("경품과 인원은 그대로 두고 고쳐 주세요.");
    }
    for (Prize prize : prizes.values()) {
      if (kept.contains(prize.id())) {
        continue;
      }
      if (started) {
        throw invalid("응모가 시작돼서 경품을 뺄 수 없어요.");
      }
      if (prize.uploaded() > 0) {
        throw invalid(prize.name() + "에 올린 기프티콘을 먼저 빼 주세요.");
      }
      promotionRepository.deletePrize(prize.id());
    }
    for (int i = 0; i < requests.size(); i++) {
      Prize changed = toPrize(saved.id(), requests.get(i));
      Prize before = prizes.get(changed.id());
      if (before == null) {
        promotionRepository.createPrize(changed, i);
        continue;
      }
      if (before.delivery() != changed.delivery()) {
        throw invalid("주는 방법을 바꾸려면 경품을 빼고 새로 더해 주세요.");
      }
      if (fixed && before.quantity() != changed.quantity()) {
        throw invalid("경품과 인원은 그대로 두고 고쳐 주세요.");
      }
      if (started && changed.quantity() < before.quantity()) {
        throw invalid("응모가 시작돼서 인원은 늘릴 수만 있어요.");
      }
      promotionRepository.updatePrize(changed, i);
    }
  }

  private Promotion lockForGifticons(UUID id, UUID prizeId) {
    Promotion promotion = promotionRepository.lock(id);
    requireNotFrozen(promotion);
    promotionRepository.findPrizes(List.of(id)).stream()
        .filter(it -> it.id().equals(prizeId) && it.delivery() == PrizeDelivery.GIFTICON).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    return promotion;
  }

  // 추첨은 발표한 뒤에도 모자란 기프티콘을 올릴 수 있다
  private void requireNotFrozen(Promotion promotion) {
    if (promotion.kind() == PromotionKind.FIRST_COME && isFrozen(promotion)) {
      throw new CustomException(ErrorCode.PROMOTION_FROZEN);
    }
  }

  private boolean isFrozen(Promotion promotion) {
    return !Instant.now().isBefore(promotion.kind() == PromotionKind.FIRST_COME ? promotion.startsAt().minus(FREEZE_BEFORE) : promotion.startsAt());
  }

  private int countMissing(Prize prize) {
    return prize.delivery() == PrizeDelivery.GIFTICON ? Math.max(0, prize.quantity() - prize.uploaded()) : 0;
  }

  private PromotionValues toValues(PromotionRequest request) {
    boolean raffle = request.kind() == PromotionKind.RAFFLE;
    if (request.kind() == PromotionKind.CREDIT) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    if (!request.endsAt().isAfter(request.startsAt())) {
      throw invalid("끝나는 때는 시작보다 뒤여야 해요.");
    }
    if (raffle && (request.announceAt() == null || request.announceAt().isBefore(request.endsAt()))) {
      throw invalid("발표하는 때는 끝나는 때이거나 그 뒤여야 해요.");
    }
    if (!request.claimBy().isAfter(raffle ? request.announceAt() : request.startsAt())) {
      throw invalid(raffle ? "받는 기한은 발표보다 뒤여야 해요." : "받는 기한은 시작보다 뒤여야 해요.");
    }
    return new PromotionValues(request.kind(), request.title().strip(), request.description().strip(), request.condition(), request.startsAt(),
        request.endsAt(), raffle ? request.announceAt() : null, request.claimBy());
  }

  private Prize toPrize(UUID promotionId, PrizeRequest request) {
    boolean gifticon = request.delivery() == PrizeDelivery.GIFTICON;
    String place = request.usePlace() == null || request.usePlace().isBlank() ? null : request.usePlace().strip();
    return new Prize(request.id(), promotionId, request.name().strip(), request.quantity(), request.price(), request.delivery(),
        gifticon ? place : null, gifticon ? request.useUntil() : null, 0);
  }

  // 띄어쓰기나 줄표만 다른 것은 같은 번호다
  private String normalize(String code) {
    String letters = code.replaceAll("[\\s-]", "");
    if (letters.length() < 8) {
      throw invalid("번호는 8자부터 60자까지 올릴 수 있어요.");
    }
    return letters;
  }

  private void record(String admin, AdminActionType type, String detail) {
    adminActionRepository.insert(admin, type, detail);
  }

  private CustomException invalid(String message) {
    return new CustomException(ErrorCode.INVALID_REQUEST, message);
  }
}
