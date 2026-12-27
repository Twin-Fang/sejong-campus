package com.twinfang.sejongcampus.shop.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.official.application.service.OfficialAccess;
import com.twinfang.sejongcampus.shop.application.dto.request.AdminShopRequest;
import com.twinfang.sejongcampus.shop.application.dto.request.PlaceRequest;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopAreaRequest;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopDealRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.AdminShopDetailResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.AdminShopRequestResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.AdminShopResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.AdminShopReviewResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopAreaResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopDealResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopReportResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopResponse;
import com.twinfang.sejongcampus.shop.core.AdminShopState;
import com.twinfang.sejongcampus.shop.infrastructure.repository.AdminShopRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopDealRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRequestRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopReviewRepository;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

/** 관리자가 구역, 가게, 제휴, 한 줄 평을 관리한다. 한 일은 모두 가게나 제휴의 관리 기록에 남긴다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminShopService {

  private static final int MAX_REPORTS = 100;

  private final AdminShopRepository adminShopRepository;
  private final ShopRepository shopRepository;
  private final ShopReviewRepository reviewRepository;
  private final ShopRequestRepository requestRepository;
  private final ShopRequestService requestService;
  private final ShopDealRepository dealRepository;
  private final ShopDealService dealService;
  private final ShopDealManager dealManager;
  private final ShopDealNotifier notifier;
  private final OfficialAccess officialAccess;
  private final FileService fileService;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public List<ShopAreaResponse> getAreas() {
    return shopRepository.findAreas();
  }

  public void createArea(ShopAreaRequest request, String adminName) {
    String name = request.name().strip();
    if (!adminShopRepository.createArea(name)) {
      throw new CustomException(ErrorCode.SHOP_AREA_TAKEN);
    }
    adminActionRepository.insert(adminName, AdminActionType.SHOP_AREA_CREATE, name);
  }

  /** 숨긴 구역은 고를 수 없게 될 뿐이고 그 구역의 가게는 그대로 보인다 */
  public void updateArea(UUID id, ShopAreaRequest request, String adminName) {
    String name = request.name().strip();
    ShopAreaResponse area = getAreas().stream().filter(it -> it.id().equals(id)).findFirst().orElseThrow(this::notFound);
    if (adminShopRepository.isAreaNameTaken(id, name)) {
      throw new CustomException(ErrorCode.SHOP_AREA_TAKEN);
    }
    adminShopRepository.updateArea(id, name, request.hidden());
    if (!area.name().equals(name)) {
      adminActionRepository.insert(adminName, AdminActionType.SHOP_AREA_UPDATE, area.name() + " → " + name);
    }
    if (area.hidden() != request.hidden()) {
      adminActionRepository.insert(adminName, request.hidden() ? AdminActionType.SHOP_AREA_HIDE : AdminActionType.SHOP_AREA_RESTORE, name);
    }
  }

  @Transactional(readOnly = true)
  public Page<AdminShopResponse> search(String query, UUID areaId, AdminShopState state, int page, int size) {
    return adminShopRepository.find(query, areaId, state, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public AdminShopDetailResponse getShop(UUID id) {
    AdminShopResponse shop = requireShop(id);
    List<AdminShopReviewResponse> reviews = adminShopRepository.findReviews(id);
    List<UUID> ids = reviews.stream().map(AdminShopReviewResponse::id).toList();
    Map<UUID, List<FileResponse>> files = fileService.findByTargets(FilePurpose.SHOP_REVIEW_IMAGE, ids);
    Map<UUID, List<FileResponse>> kept = fileService.findKept(ids);
    return new AdminShopDetailResponse(shop, requestRepository.findByShop(id, requestService.requiredVotes()), dealService.getForAdmin(id),
        reviews.stream().map(it -> it.withFiles((it.deletedAt() == null ? files : kept).getOrDefault(it.id(), List.of()))).toList(),
        adminShopRepository.findReports(id, null, PageRequest.of(0, MAX_REPORTS)).getContent(), adminActionRepository.findByTarget(id));
  }

  /** 고르는 것을 바꾸거나 카카오 장소를 다시 연결한다 */
  public void update(UUID id, AdminShopRequest request, String adminName) {
    shopRepository.lock(id);
    ShopResponse shop = requireShop(id).shop();
    PlaceRequest place = request.place();
    if (adminShopRepository.isPlaceTaken(id, place.placeId())) {
      throw new CustomException(ErrorCode.SHOP_PLACE_TAKEN);
    }
    adminShopRepository.update(id, request);
    boolean relinked = !shop.placeId().equals(place.placeId());
    record(adminName, relinked ? AdminActionType.SHOP_RELINK : AdminActionType.SHOP_UPDATE,
        shop.query().equals(place.query().strip()) ? shop.query() : shop.query() + " → " + place.query().strip(), id);
  }

  @Transactional(readOnly = true)
  public Page<AdminShopRequestResponse> getRequests(boolean open, int page, int size) {
    return requestRepository.findForAdmin(open, requestService.requiredVotes(), PageRequest.of(page, size));
  }

  /** 추천을 기다리지 않고 등록한다. 추천을 채우지 못했거나 내린 가게도 등록할 수 있다 */
  public void list(UUID id, String adminName) {
    shopRepository.lock(id);
    AdminShopResponse shop = requireShop(id);
    if (shop.hiddenReason() != null || shop.shop().listed()) {
      throw new CustomException(ErrorCode.SHOP_CHANGED);
    }
    requestService.register(id);
    record(adminName, AdminActionType.SHOP_LIST, shop.shop().query(), id);
  }

  public void closeRequest(UUID id, String reason, String adminName) {
    String why = blankToNull(reason);
    if (why == null) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "까닭을 적어 주세요.");
    }
    AdminShopRequestResponse request = requestService.close(id, why);
    record(adminName, AdminActionType.SHOP_REQUEST_CLOSE, withReason(request.shop().query(), why), request.shop().id());
  }

  /** 숨기면 제휴도 함께 보이지 않아 제휴한 단체에 알린다. 가게의 신고가 있으면 함께 처리한 것이 된다 */
  public void setHidden(UUID id, String reason, String adminName) {
    AdminShopResponse shop = requireShop(id);
    String name = shop.shop().query(), why = blankToNull(reason);
    adminShopRepository.setHidden(id, why);
    dealRepository.findOngoingAccounts(id).forEach(accountId -> notifier.notify(accountId, name + (why == null ? " 제휴를 다시 보이게 했어요" : " 제휴를 숨겼어요"),
        why == null ? "가게를 다시 볼 수 있어요." : "가게를 숨겨서 제휴도 보이지 않아요. 까닭: " + why));
    if (why != null) {
      adminShopRepository.handleReports(id, null, adminName);
    }
    record(adminName, why == null ? AdminActionType.SHOP_RESTORE : AdminActionType.SHOP_HIDE, withReason(name, why), id);
  }

  @Transactional(readOnly = true)
  public List<ShopDealResponse> getDeals() {
    return dealService.getForAdmin(null);
  }

  /** 붙이지 않은 사진은 하루 뒤에 지운다 */
  public FileResponse uploadPhoto(MultipartFile file) {
    return fileService.upload(null, FilePurpose.SHOP_DEAL_IMAGE, file);
  }

  public UUID createDeal(UUID accountId, ShopDealRequest request, String adminName) {
    officialAccess.requireOpen(accountId);
    UUID id = dealManager.create(accountId, request, null);
    ShopDealResponse deal = requireDeal(id);
    recordDeal(adminName, AdminActionType.SHOP_DEAL_CREATE, deal, null);
    return id;
  }

  public void updateDeal(UUID id, ShopDealRequest request, String adminName) {
    dealManager.update(requireDeal(id), request, null);
    ShopDealResponse deal = requireDeal(id);
    notifier.notify(deal.account().id(), deal.name() + " 제휴를 세종캠퍼스에서 고쳤어요", "지금 내용: " + deal.benefit());
    recordDeal(adminName, AdminActionType.SHOP_DEAL_UPDATE, deal, null);
  }

  public void setDealHidden(UUID id, String reason, String adminName) {
    ShopDealResponse deal = requireDeal(id);
    String why = blankToNull(reason);
    dealRepository.setHidden(id, why);
    notifier.notify(deal.account().id(), deal.name() + (why == null ? " 제휴를 다시 보이게 했어요" : " 제휴를 숨겼어요"),
        why == null ? "이제 학생들이 볼 수 있어요." : "까닭: " + why);
    recordDeal(adminName, why == null ? AdminActionType.SHOP_DEAL_RESTORE : AdminActionType.SHOP_DEAL_HIDE, deal, why);
  }

  @Transactional(readOnly = true)
  public Page<ShopReportResponse> getReports(boolean open, int page, int size) {
    return adminShopRepository.findReports(null, open, PageRequest.of(page, size));
  }

  /** 가게의 신고를 처리한 것으로 끝낸다. 가게는 그대로 둔다 */
  public void handleReports(UUID id, String adminName) {
    AdminShopResponse shop = requireShop(id);
    if (adminShopRepository.handleReports(id, null, adminName)) {
      record(adminName, AdminActionType.SHOP_REPORT_HANDLE, shop.shop().query(), id);
    }
  }

  public void setReviewHidden(UUID id, String reason, String adminName) {
    AdminShopReviewResponse review = requireReview(id);
    String why = blankToNull(reason);
    adminShopRepository.setReviewHidden(id, why);
    adminShopRepository.handleReports(null, id, adminName);
    recordReview(adminName, why == null ? AdminActionType.SHOP_REVIEW_RESTORE : AdminActionType.SHOP_REVIEW_HIDE, review, why);
  }

  /** 한 줄 평은 그대로 두고 신고만 문제없음으로 끝낸다 */
  public void dismissReviewReports(UUID id, String adminName) {
    AdminShopReviewResponse review = requireReview(id);
    if (adminShopRepository.handleReports(null, id, adminName)) {
      recordReview(adminName, AdminActionType.SHOP_REVIEW_DISMISS, review, null);
    }
  }

  @Transactional(readOnly = true)
  public StoredFile getReviewPhoto(UUID id, UUID photoId) {
    return fileService.getAttached(FilePurpose.SHOP_REVIEW_IMAGE, id, photoId);
  }

  private void recordDeal(String adminName, AdminActionType type, ShopDealResponse deal, String why) {
    record(adminName, type, withReason(deal.account().name() + " · " + deal.name() + " · " + deal.benefit(), why), deal.shop() == null ? deal.id() : deal.shop().id());
  }

  private void recordReview(String adminName, AdminActionType type, AdminShopReviewResponse review, String why) {
    adminActionRepository.insert(adminName, type, review.writer().studentId(), withReason(review.content(), why), reviewRepository.findShopId(review.id()));
  }

  private void record(String adminName, AdminActionType type, String detail, UUID targetId) {
    adminActionRepository.insert(adminName, type, "", detail, targetId);
  }

  private String withReason(String text, String why) {
    return why == null ? text : text + " · 까닭: " + why;
  }

  private String blankToNull(String reason) {
    return reason == null || reason.isBlank() ? null : reason.strip();
  }

  private AdminShopResponse requireShop(UUID id) {
    return adminShopRepository.findShop(id).orElseThrow(this::notFound);
  }

  private ShopDealResponse requireDeal(UUID id) {
    return dealRepository.find(id).orElseThrow(this::notFound);
  }

  private AdminShopReviewResponse requireReview(UUID id) {
    return adminShopRepository.findReview(id).orElseThrow(this::notFound);
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
