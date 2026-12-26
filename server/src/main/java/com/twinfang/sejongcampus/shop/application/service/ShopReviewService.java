package com.twinfang.sejongcampus.shop.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.community.application.service.CommunityModerationService;
import com.twinfang.sejongcampus.community.application.service.CommunityRestrictionService;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopReviewRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopReviewResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopReviewResponse.Photo;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopMark;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRequestRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopReviewRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopReviewRepository.Author;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopReviewRepository.Mine;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 학생의 한 줄 평 */
@Service
@RequiredArgsConstructor
@Transactional
public class ShopReviewService {

  private static final int MAX_PER_DAY = 10;

  private final ShopReviewRepository reviewRepository;
  private final ShopRepository shopRepository;
  private final ShopRequestRepository requestRepository;
  private final ShopService shopService;
  private final CommunityRestrictionService restrictionService;
  private final CommunityModerationService moderationService;
  private final FileService fileService;

  @Transactional(readOnly = true)
  public Page<ShopReviewResponse> getReviews(UUID shopId, UUID memberId, int page, int size) {
    Page<ShopReviewResponse> reviews = reviewRepository.find(shopService.requireShop(shopId, memberId).id(), memberId, PageRequest.of(page, size));
    Map<UUID, ShopReviewResponse> withPhotos = withPhotos(reviews.getContent());
    return reviews.map(review -> withPhotos.get(review.id()));
  }

  /** 등록 요청에 함께 보일 한 줄 평. 볼 수 없는 것은 빠진다 */
  Map<UUID, ShopReviewResponse> getVisible(Collection<UUID> ids, UUID memberId) {
    return withPhotos(reviewRepository.findVisible(ids, memberId));
  }

  private Map<UUID, ShopReviewResponse> withPhotos(List<ShopReviewResponse> reviews) {
    Map<UUID, List<FileResponse>> files = fileService.findByTargets(FilePurpose.SHOP_REVIEW_IMAGE, reviews.stream().map(ShopReviewResponse::id).toList());
    return reviews.stream().collect(Collectors.toMap(ShopReviewResponse::id, review -> review.withPhotos(files.getOrDefault(review.id(), List.of()).stream()
        .map(file -> new Photo(file.id(), "/api/shop-reviews/" + review.id() + "/photos/" + file.id())).toList())));
  }

  @Transactional(readOnly = true)
  public StoredFile getPhoto(UUID id, UUID photoId, UUID memberId) {
    requireVisible(id, memberId);
    return fileService.getAttached(FilePurpose.SHOP_REVIEW_IMAGE, id, photoId);
  }

  /** 추천 맛집이나 제휴 매장에 한 줄을 쓴다. 쓰면 또 갈래요도 켠다. 제휴 매장이 이것으로 추천 맛집이 되지는 않는다 */
  public UUID create(UUID memberId, ShopReviewRequest request) {
    requireWritable(memberId);
    if (request.shopId() == null) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "가게를 골라 주세요.");
    }
    shopRepository.lock(request.shopId());
    ShopResponse shop = shopService.requireShop(request.shopId(), memberId);
    if (reviewRepository.findMine(shop.id(), memberId).isPresent()) {
      throw new CustomException(ErrorCode.SHOP_REVIEWED);
    }
    write(shop.id(), memberId, request);
    shopRepository.mark(ShopMark.AGAIN, shop.id(), memberId);
    return shop.id();
  }

  /** 등록 요청의 한 줄 평도 하루에 쓸 수 있는 수에 넣는다 */
  void requireWritable(UUID memberId) {
    restrictionService.requireWritable(memberId);
    if (reviewRepository.countToday(memberId) >= MAX_PER_DAY) {
      throw new CustomException(ErrorCode.TOO_MANY_SHOP_REVIEWS);
    }
  }

  /** 등록 요청에 쓸 한 줄 평. 제휴 매장이나 지난 요청에 써 둔 것이 있으면 그것을 고쳐 쓴다. 숨긴 것은 되살리지 않고 새로 쓴다 */
  UUID writeForRequest(UUID shopId, UUID memberId, ShopReviewRequest request) {
    Optional<Mine> mine = reviewRepository.findMine(shopId, memberId);
    if (mine.isEmpty() || mine.get().hidden()) {
      mine.ifPresent(it -> remove(it.id()));
      return write(shopId, memberId, request);
    }
    UUID id = mine.get().id();
    change(id, memberId, request);
    reviewRepository.renew(id, request.authorDisplay());
    return id;
  }

  private UUID write(UUID shopId, UUID memberId, ShopReviewRequest request) {
    UUID id = reviewRepository.create(shopId, memberId, request);
    fileService.replace(FilePurpose.SHOP_REVIEW_IMAGE, id, memberId, request.photoIds());
    return id;
  }

  private void remove(UUID id) {
    reviewRepository.delete(id);
    fileService.deleteAll(FilePurpose.SHOP_REVIEW_IMAGE, id, true);
  }

  /** 다른 학생이 보고 추천한 글이 바뀌지 않게 추천받는 동안에는 고칠 수 없다 */
  public void update(UUID id, UUID memberId, ShopReviewRequest request) {
    restrictionService.requireWritable(memberId);
    requireMine(id, memberId);
    shopRepository.lock(reviewRepository.findShopId(id));
    if (reviewRepository.isRequested(id)) {
      throw new CustomException(ErrorCode.SHOP_REVIEW_REQUESTED);
    }
    change(id, memberId, request);
  }

  private void change(UUID id, UUID memberId, ShopReviewRequest request) {
    reviewRepository.update(id, request);
    fileService.replace(FilePurpose.SHOP_REVIEW_IMAGE, id, memberId, request.photoIds());
  }

  /** 추천받는 중인 요청의 한 줄 평을 지우면 요청도 그만둔다 */
  public void delete(UUID id, UUID memberId) {
    requireMine(id, memberId);
    shopRepository.lock(reviewRepository.findShopId(id));
    remove(id);
    requestRepository.closeByReview(id);
  }

  public void report(UUID id, UUID memberId, ReportRequest request) {
    requireOthers(id, memberId);
    reviewRepository.report(id, memberId, request.reason(), request.detail());
  }

  public void block(UUID id, UUID memberId) {
    Author author = requireOthers(id, memberId);
    moderationService.block(memberId, author.memberId(), author.display());
  }

  private Author requireVisible(UUID id, UUID memberId) {
    return reviewRepository.findVisibleAuthor(id, memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private void requireMine(UUID id, UUID memberId) {
    if (!requireVisible(id, memberId).memberId().equals(memberId)) {
      throw new CustomException(ErrorCode.FORBIDDEN);
    }
  }

  private Author requireOthers(UUID id, UUID memberId) {
    Author author = requireVisible(id, memberId);
    if (author.memberId().equals(memberId)) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    return author;
  }
}
