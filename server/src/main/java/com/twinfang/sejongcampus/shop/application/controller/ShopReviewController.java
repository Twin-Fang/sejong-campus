package com.twinfang.sejongcampus.shop.application.controller;

import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopReviewRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopReviewResponse;
import com.twinfang.sejongcampus.shop.application.service.ShopReviewService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 학생의 한 줄 평. 커뮤니티 이용에 동의한 학생만 쓰고 본다 */
@RestController
@RequestMapping("/api/shop-reviews")
@RequiredArgsConstructor
public class ShopReviewController {

  private final ShopReviewService reviewService;
  private final FileDownload fileDownload;

  @GetMapping
  public PagedModel<ShopReviewResponse> getReviews(@AuthenticationPrincipal Jwt jwt, @RequestParam UUID shopId,
      @RequestParam(defaultValue = "0") @Min(0) int page, @RequestParam(defaultValue = "20") @Min(1) @Max(50) int size) {
    return new PagedModel<>(reviewService.getReviews(shopId, memberId(jwt), page, size));
  }

  @GetMapping("/{id}/photos/{photoId}")
  public ResponseEntity<Resource> getPhoto(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID photoId) {
    return fileDownload.respondRechecked(reviewService.getPhoto(id, photoId, memberId(jwt)));
  }

  /** 추천한 가게의 id를 준다 */
  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse create(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody ShopReviewRequest request) {
    return new CreatedResponse(reviewService.create(memberId(jwt), request));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ShopReviewRequest request) {
    reviewService.update(id, memberId(jwt), request);
  }

  @DeleteMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    reviewService.delete(id, memberId(jwt));
  }

  @PutMapping("/{id}/report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @Valid @RequestBody ReportRequest request) {
    reviewService.report(id, memberId(jwt), request);
  }

  @PutMapping("/{id}/block")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void block(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    reviewService.block(id, memberId(jwt));
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
