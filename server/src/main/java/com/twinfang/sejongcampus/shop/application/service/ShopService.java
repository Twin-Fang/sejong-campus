package com.twinfang.sejongcampus.shop.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.shop.application.dto.request.PlaceRequest;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopReportRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopAreaResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopDetailResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopPlaceResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopResponse;
import com.twinfang.sejongcampus.shop.core.ShopFilter;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopMark;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRepository.Claimed;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRequestRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopReviewRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 학생이 보는 학교 주변 가게 */
@Service
@RequiredArgsConstructor
@Transactional
public class ShopService {

  private final ShopRepository shopRepository;
  private final ShopReviewRepository reviewRepository;
  private final ShopDealService dealService;
  private final ShopRequestRepository requestRepository;

  @Transactional(readOnly = true)
  public List<ShopAreaResponse> getAreas() {
    return shopRepository.findAreas().stream().filter(it -> !it.hidden()).toList();
  }

  @Transactional(readOnly = true)
  public Page<ShopResponse> search(ShopFilter filter, UUID memberId, int page, int size) {
    return shopRepository.find(filter, memberId, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public Page<ShopResponse> getSaved(UUID memberId, int page, int size) {
    return shopRepository.findSaved(memberId, PageRequest.of(page, size));
  }

  /** 카카오맵에서 찾은 장소 가운데 이미 있는 것 */
  @Transactional(readOnly = true)
  public List<ShopPlaceResponse> getPlaces(List<String> placeIds, UUID memberId) {
    return shopRepository.findPlaces(placeIds, memberId);
  }

  @Transactional(readOnly = true)
  public ShopDetailResponse getShop(UUID id, UUID memberId) {
    ShopResponse shop = requireShop(id, memberId);
    return new ShopDetailResponse(shop, shopRepository.isMarked(ShopMark.AGAIN, shop.id(), memberId), shopRepository.isMarked(ShopMark.SAVE, shop.id(), memberId),
        shopRepository.findMenus(shop.id()), dealService.getByShop(shop.id(), memberId), requestRepository.findOpenId(shop.id()).orElse(null));
  }

  public void mark(ShopMark mark, UUID id, UUID memberId) {
    shopRepository.mark(mark, requireShop(id, memberId).id(), memberId);
  }

  public void unmark(ShopMark mark, UUID id, UUID memberId) {
    shopRepository.unmark(mark, requireShop(id, memberId).id(), memberId);
  }

  public void report(UUID id, UUID memberId, ShopReportRequest request) {
    reviewRepository.reportShop(requireShop(id, memberId).id(), memberId, request.reason(), request.detail());
  }

  /** 고른 장소의 가게를 잠근다. 없으면 넣는다 */
  Claimed claim(PlaceRequest place) {
    requireArea(place.areaId());
    Claimed shop = shopRepository.claim(place);
    if (shop.hidden()) {
      throw new CustomException(ErrorCode.SHOP_HIDDEN);
    }
    return shop;
  }

  /** 숨긴 구역은 새로 고를 수 없다 */
  void requireArea(UUID areaId) {
    if (areaId != null && getAreas().stream().noneMatch(it -> it.id().equals(areaId))) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "구역을 다시 골라 주세요.");
    }
  }

  ShopResponse requireShop(UUID id, UUID memberId) {
    return shopRepository.findVisible(id, memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
