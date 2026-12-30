package com.twinfang.sejongcampus.promotion.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.promotion.application.dto.request.GifticonCodesRequest;
import com.twinfang.sejongcampus.promotion.application.dto.request.PromotionRequest;
import com.twinfang.sejongcampus.promotion.application.dto.request.ReceiverRequest;
import com.twinfang.sejongcampus.promotion.application.dto.request.RedrawRequest;
import com.twinfang.sejongcampus.promotion.application.dto.response.AdminPromotionResponse;
import com.twinfang.sejongcampus.promotion.application.dto.response.AdminPromotionSummaryResponse;
import com.twinfang.sejongcampus.promotion.application.service.AdminPromotionService;
import com.twinfang.sejongcampus.promotion.application.service.PromotionDesk;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionEntryRepository.ApplicantRow;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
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
import org.springframework.web.multipart.MultipartFile;

/** 크레딧 이벤트를 만들고 고치는 일은 /api/admin/missions/events에 있다. 목록은 여기서 함께 준다 */
@RestController
@RequestMapping("/api/admin/promotions")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.PROMOTION)
public class AdminPromotionController {

  private final AdminPromotionService promotionService;
  private final PromotionDesk promotionDesk;
  private final AdminAuthService adminAuthService;

  @GetMapping
  @AdminAccess({AdminPermission.PROMOTION, AdminPermission.BANNER, AdminPermission.MISSION})
  public List<AdminPromotionSummaryResponse> getPromotions() {
    return promotionService.getPromotions();
  }

  @GetMapping("/{id}")
  public AdminPromotionResponse getPromotion(@PathVariable UUID id) {
    return promotionService.getPromotion(id);
  }

  @GetMapping("/{id}/applicants")
  public PagedModel<ApplicantRow> getApplicants(@PathVariable UUID id, @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(promotionService.getApplicants(id, page, size));
  }

  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public UUID create(@Valid @RequestBody PromotionRequest request, @AuthenticationPrincipal Jwt jwt) {
    UUID id = promotionService.create(request, name(jwt));
    promotionDesk.refresh();
    return id;
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@PathVariable UUID id, @Valid @RequestBody PromotionRequest request, @AuthenticationPrincipal Jwt jwt) {
    promotionService.update(id, request, name(jwt));
    promotionDesk.refresh();
  }

  @PostMapping("/{id}/stop")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void stop(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    promotionService.setStopped(id, true, name(jwt));
    promotionDesk.refresh();
  }

  @PostMapping("/{id}/resume")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void resume(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    promotionService.setStopped(id, false, name(jwt));
    promotionDesk.refresh();
  }

  @PostMapping(value = "/{id}/image", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void changeImage(@PathVariable UUID id, @RequestParam MultipartFile file, @AuthenticationPrincipal Jwt jwt) {
    promotionService.changeImage(id, file, name(jwt));
  }

  @PostMapping("/{id}/prizes/{prizeId}/codes")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void addCodes(@PathVariable UUID id, @PathVariable UUID prizeId, @Valid @RequestBody GifticonCodesRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    promotionService.addCodes(id, prizeId, request.codes(), name(jwt));
    promotionDesk.refresh();
  }

  @PostMapping(value = "/{id}/prizes/{prizeId}/images", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void addImage(@PathVariable UUID id, @PathVariable UUID prizeId, @RequestParam MultipartFile file, @AuthenticationPrincipal Jwt jwt) {
    promotionService.addImage(id, prizeId, file, name(jwt));
    promotionDesk.refresh();
  }

  @DeleteMapping("/{id}/gifticons/{gifticonId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void removeGifticon(@PathVariable UUID id, @PathVariable UUID gifticonId, @AuthenticationPrincipal Jwt jwt) {
    promotionService.removeGifticon(id, gifticonId, name(jwt));
    promotionDesk.refresh();
  }

  @PostMapping("/{id}/winners/{winnerId}/redraw")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void redraw(@PathVariable UUID id, @PathVariable UUID winnerId, @Valid @RequestBody RedrawRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    promotionService.redraw(id, winnerId, request, name(jwt));
  }

  @GetMapping("/{id}/winners/{winnerId}/receiver")
  public ResponseEntity<ReceiverRequest> getReceiver(@PathVariable UUID id, @PathVariable UUID winnerId, @AuthenticationPrincipal Jwt jwt) {
    return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(promotionService.getReceiver(id, winnerId, name(jwt)));
  }

  @PostMapping("/{id}/winners/{winnerId}/sent")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void markSent(@PathVariable UUID id, @PathVariable UUID winnerId, @AuthenticationPrincipal Jwt jwt) {
    promotionService.markSent(id, winnerId, name(jwt));
  }

  private String name(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
