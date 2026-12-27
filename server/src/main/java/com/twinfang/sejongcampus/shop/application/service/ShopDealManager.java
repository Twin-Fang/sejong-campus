package com.twinfang.sejongcampus.shop.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.official.application.service.OfficialAccess;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopDealRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopDealResponse;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopDealRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRepository;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

/** 단체를 맡은 학생이 제휴를 올리고 고친다. 관리자도 create와 update를 함께 쓴다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ShopDealManager {

  static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final ShopDealRepository dealRepository;
  private final ShopRepository shopRepository;
  private final ShopService shopService;
  private final OfficialAccess access;
  private final CommunityRestrictionService restrictionService;
  private final FileService fileService;

  /** 하나라도 올릴 수 없으면 모두 올리지 않는다 */
  public void create(UUID accountId, UUID memberId, List<ShopDealRequest> deals) {
    requireWritable(accountId, memberId);
    // 여러 가게를 잠그는 순서를 맞춘다
    deals.stream().sorted(Comparator.comparing(deal -> deal.place() == null ? "" : deal.place().placeId())).forEach(deal -> create(accountId, deal, memberId));
  }

  public void update(UUID accountId, UUID id, UUID memberId, ShopDealRequest request) {
    requireWritable(accountId, memberId);
    update(requireDeal(accountId, id), request, memberId);
  }

  public void end(UUID accountId, UUID id, UUID memberId) {
    requireWritable(accountId, memberId);
    dealRepository.end(requireDeal(accountId, id).id());
  }

  public void delete(UUID accountId, UUID id, UUID memberId) {
    requireWritable(accountId, memberId);
    dealRepository.delete(requireDeal(accountId, id).id());
    fileService.deleteAll(FilePurpose.SHOP_DEAL_IMAGE, id, false);
  }

  /** memberId는 올린 학생이고 관리자면 null이다 */
  UUID create(UUID accountId, ShopDealRequest request, UUID memberId) {
    boolean nearby = request.place() != null;
    if (nearby == StringUtils.hasText(request.name())) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "매장을 고르거나 제휴한 곳의 이름을 적어 주세요.");
    }
    requireNotPast(request.endsOn());
    UUID shopId = nearby ? shopService.claim(request.place()).id() : null;
    if (shopId != null) {
      requireNoOngoing(accountId, shopId, null);
      changeArea(shopId, request.areaId());
    }
    UUID id = dealRepository.create(accountId, shopId, request, memberId);
    replacePhoto(id, memberId, request.photoId());
    return id;
  }

  void update(ShopDealResponse deal, ShopDealRequest request, UUID memberId) {
    UUID shopId = deal.shop() == null ? null : deal.shop().id();
    if (shopId == null && !StringUtils.hasText(request.name())) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "제휴한 곳의 이름을 적어 주세요.");
    }
    requireNotPast(request.endsOn());
    if (shopId != null) {
      shopRepository.lock(shopId);
      requireNoOngoing(deal.account().id(), shopId, deal.id());
      if (request.areaId() != null && !request.areaId().equals(deal.shop().areaId())) {
        changeArea(shopId, request.areaId());
      }
    }
    dealRepository.update(deal.id(), shopId, request);
    replacePhoto(deal.id(), memberId, request.photoId());
  }

  private void changeArea(UUID shopId, UUID areaId) {
    if (areaId != null) {
      shopService.requireArea(areaId);
      shopRepository.changeArea(shopId, areaId);
    }
  }

  private void replacePhoto(UUID id, UUID memberId, UUID photoId) {
    fileService.replace(FilePurpose.SHOP_DEAL_IMAGE, id, memberId, Stream.ofNullable(photoId).toList());
  }

  private void requireWritable(UUID accountId, UUID memberId) {
    restrictionService.requireWritable(memberId);
    access.requireWritable(accountId, memberId);
  }

  private ShopDealResponse requireDeal(UUID accountId, UUID id) {
    return dealRepository.find(id).filter(deal -> deal.account().id().equals(accountId)).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private void requireNoOngoing(UUID accountId, UUID shopId, UUID exceptId) {
    if (dealRepository.hasOngoing(accountId, shopId, exceptId)) {
      throw new CustomException(ErrorCode.SHOP_DEAL_ONGOING);
    }
  }

  private void requireNotPast(LocalDate endsOn) {
    if (endsOn != null && endsOn.isBefore(LocalDate.now(SEOUL))) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "끝나는 날을 오늘이나 그 뒤로 골라 주세요.");
    }
  }
}
