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
import com.twinfang.sejongcampus.shop.application.dto.response.ShopReviewResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopReviewResponse.Photo;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopMark;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopReviewRepository;
import com.twinfang.sejongcampus.shop.infrastructure.repository.ShopReviewRepository.Author;
import java.util.List;
import java.util.Map;
import java.util.UUID;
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
  private final ShopService shopService;
  private final CommunityRestrictionService restrictionService;
  private final CommunityModerationService moderationService;
  private final FileService fileService;

  @Transactional(readOnly = true)
  public Page<ShopReviewResponse> getReviews(UUID shopId, UUID memberId, int page, int size) {
    Page<ShopReviewResponse> reviews = reviewRepository.find(shopService.requireShop(shopId, memberId).id(), memberId, PageRequest.of(page, size));
    Map<UUID, List<FileResponse>> files = fileService.findByTargets(FilePurpose.SHOP_REVIEW_IMAGE, reviews.stream().map(ShopReviewResponse::id).toList());
    return reviews.map(review -> review.withPhotos(files.getOrDefault(review.id(), List.of()).stream()
        .map(file -> new Photo(file.id(), "/api/shop-reviews/" + review.id() + "/photos/" + file.id())).toList()));
  }

  @Transactional(readOnly = true)
  public StoredFile getPhoto(UUID id, UUID photoId, UUID memberId) {
    requireVisible(id, memberId);
    return fileService.getAttached(FilePurpose.SHOP_REVIEW_IMAGE, id, photoId);
  }

  /** 추천한 가게의 id를 준다. 추천하면 또 갈래요도 켠다 */
  public UUID create(UUID memberId, ShopReviewRequest request) {
    restrictionService.requireWritable(memberId);
    if (reviewRepository.countToday(memberId) >= MAX_PER_DAY) {
      throw new CustomException(ErrorCode.TOO_MANY_SHOP_REVIEWS);
    }
    UUID shopId = shopService.findOrCreate(request.shopId(), request.newShop(), memberId);
    if (reviewRepository.hasMine(shopId, memberId)) {
      throw new CustomException(ErrorCode.SHOP_REVIEWED);
    }
    UUID id = reviewRepository.create(shopId, memberId, request);
    fileService.replace(FilePurpose.SHOP_REVIEW_IMAGE, id, memberId, request.photoIds());
    shopRepository.mark(ShopMark.AGAIN, shopId, memberId);
    return shopId;
  }

  public void update(UUID id, UUID memberId, ShopReviewRequest request) {
    restrictionService.requireWritable(memberId);
    requireMine(id, memberId);
    reviewRepository.update(id, request);
    fileService.replace(FilePurpose.SHOP_REVIEW_IMAGE, id, memberId, request.photoIds());
  }

  public void delete(UUID id, UUID memberId) {
    requireMine(id, memberId);
    reviewRepository.delete(id);
    fileService.deleteAll(FilePurpose.SHOP_REVIEW_IMAGE, id, true);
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
