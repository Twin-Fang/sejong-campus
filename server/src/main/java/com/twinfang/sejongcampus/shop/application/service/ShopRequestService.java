package com.twinfang.sejongcampus.shop.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingChanged;
import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopRequestRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.AdminShopRequestResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopRequestResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopReviewResponse;
import com.twinfang.sejongcampus.shop.core.ShopFilter;
import com.twinfang.sejongcampus.shop.core.ShopRequestState;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopMark;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRepository.Claimed;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRequestRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRequestRepository.Registered;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRequestRepository.Row;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.context.event.EventListener;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 추천 맛집으로 등록해 달라는 요청과 다른 학생의 추천. 바꾸는 일은 모두 가게의 줄을 잠근 뒤에 하므로
 * 서버가 두 대여도 같은 가게를 두 번 요청하거나 두 번 등록하지 않는다
 */
@Service
@RequiredArgsConstructor
@Transactional
public class ShopRequestService {

  private static final int OPEN_HOURS = 24;
  private static final int ENDED_DAYS = 7;

  private final ShopRequestRepository requestRepository;
  private final ShopRepository shopRepository;
  private final ShopService shopService;
  private final ShopReviewService reviewService;
  private final CommunityRestrictionService restrictionService;
  private final SettingService settingService;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public Page<ShopRequestResponse> getOpen(ShopFilter filter, UUID memberId, int page, int size) {
    Page<Row> rows = requestRepository.findOpen(filter, memberId, PageRequest.of(page, size));
    Map<UUID, ShopRequestResponse> responses = toResponses(rows.getContent(), memberId);
    return rows.map(row -> responses.get(row.id()));
  }

  /** 며칠 안에 요청했지만 등록하지 못한 가게 */
  @Transactional(readOnly = true)
  public List<ShopRequestResponse> getMyEnded(UUID memberId) {
    List<Row> rows = requestRepository.findMyEnded(memberId, ENDED_DAYS);
    Map<UUID, ShopRequestResponse> responses = toResponses(rows, memberId);
    return rows.stream().map(row -> responses.get(row.id())).toList();
  }

  @Transactional(readOnly = true)
  public ShopRequestResponse get(UUID id, UUID memberId) {
    return toResponses(List.of(require(id, memberId)), memberId).get(id);
  }

  public UUID create(UUID memberId, ShopRequestRequest request) {
    reviewService.requireWritable(memberId);
    Claimed shop = shopService.claim(request.place());
    if (shop.listed()) {
      throw new CustomException(ErrorCode.SHOP_LISTED);
    }
    if (requestRepository.findOpenId(shop.id()).isPresent()) {
      throw new CustomException(ErrorCode.SHOP_REQUESTED);
    }
    reviewService.clear(shop.id());
    UUID reviewId = reviewService.write(shop.id(), memberId, request.review());
    return requestRepository.create(shop.id(), memberId, reviewId, OPEN_HOURS);
  }

  /** 한 학생이 한 번 추천한다. 정한 수를 채우면 바로 등록한다 */
  public ShopRequestResponse vote(UUID id, UUID memberId) {
    restrictionService.requireWritable(memberId);
    UUID shopId = require(id, memberId).shop().id();
    shopRepository.lock(shopId);
    Row request = require(id, memberId);
    if (request.memberId().equals(memberId)) {
      throw new CustomException(ErrorCode.SHOP_REQUEST_MINE);
    }
    if (request.voted()) {
      throw new CustomException(ErrorCode.SHOP_VOTED);
    }
    if (request.state() != ShopRequestState.OPEN) {
      throw new CustomException(ErrorCode.SHOP_REQUEST_ENDED);
    }
    requestRepository.vote(id, memberId);
    // 추천 수는 잠근 뒤에 읽는다. 관리자가 수를 바꾸는 일과 겹쳐도 어느 한쪽이 등록한다
    if (requestRepository.countVotes(id) >= requiredVotes()) {
      register(shopId);
    }
    return get(id, memberId);
  }

  /** 관리자가 수를 줄여 이미 채운 요청이 생기면 바로 등록한다. 설정을 저장하는 트랜잭션 안에서 돈다 */
  @EventListener
  public void registerFilled(SettingChanged changed) {
    if (changed.definition() == SettingDefinition.SHOP_REQUIRED_VOTES) {
      requestRepository.lockOpen();
      requestRepository.findFilled(requiredVotes()).forEach(this::register);
    }
  }

  int requiredVotes() {
    return settingService.getInt(SettingDefinition.SHOP_REQUIRED_VOTES);
  }

  /** 잠근 가게를 추천 맛집으로 등록하고 요청한 학생에게 알린다. 학생이 그만둔 요청뿐이면 알릴 학생이 없다 */
  void register(UUID shopId) {
    shopRepository.setListed(shopId);
    requestRepository.register(shopId).ifPresent(request -> {
      shopRepository.mark(ShopMark.AGAIN, shopId, request.memberId());
      notify(request, "SHOP_REQUEST_LISTED", "추천한 가게를 등록했어요", "/nearby/" + shopId);
    });
  }

  /** 관리자가 요청을 내린다 */
  AdminShopRequestResponse close(UUID id, String reason) {
    AdminShopRequestResponse request = requireForAdmin(id);
    shopRepository.lock(request.shop().id());
    if (requireForAdmin(id).state() != ShopRequestState.OPEN) {
      throw new CustomException(ErrorCode.SHOP_CHANGED);
    }
    requestRepository.close(id, reason);
    notify(new Registered(id, request.requester().memberId()), "SHOP_REQUEST_CLOSED", "추천한 가게의 등록 요청을 내렸어요", "/nearby/requests/" + id);
    return request;
  }

  // 같은 요청의 같은 소식은 한 번만 간다. 카카오의 가게 이름은 알림에 남길 수 없어 학생이 친 검색어를 쓴다
  private void notify(Registered request, String event, String title, String path) {
    String query = requireForAdmin(request.id()).shop().query();
    eventPublisher.publishEvent(new NotificationRequested(request.memberId(), NotificationKind.SHOP_REQUEST, event + ":" + request.id(), title,
        "‘" + query + "’ 검색으로 고른 가게예요.", path));
  }

  private Row require(UUID id, UUID memberId) {
    return requestRepository.find(id, memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private AdminShopRequestResponse requireForAdmin(UUID id) {
    return requestRepository.findForAdmin(id, requiredVotes()).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private Map<UUID, ShopRequestResponse> toResponses(List<Row> rows, UUID memberId) {
    int required = requiredVotes();
    Map<UUID, ShopReviewResponse> reviews = reviewService.getVisible(rows.stream().map(Row::reviewId).toList(), memberId);
    return rows.stream().map(row -> {
      boolean mine = row.memberId().equals(memberId);
      return new ShopRequestResponse(row.id(), row.shop(), reviews.get(row.reviewId()), row.votes(), required, row.voted(), mine, row.state(),
          mine ? row.closedReason() : null, row.expiresAt());
    }).collect(Collectors.toMap(ShopRequestResponse::id, it -> it));
  }
}
