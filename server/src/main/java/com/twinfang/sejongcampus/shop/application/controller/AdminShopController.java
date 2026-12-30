package com.twinfang.sejongcampus.shop.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.community.application.dto.response.CreatedResponse;
import com.twinfang.sejongcampus.file.application.controller.FileDownload;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.shop.application.dto.request.AdminShopDealRequest;
import com.twinfang.sejongcampus.shop.application.dto.request.AdminShopRequest;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopAreaRequest;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopDealRequest;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopHiddenRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.AdminShopDetailResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.AdminShopRequestResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.AdminShopResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopAreaResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopDealResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopReportResponse;
import com.twinfang.sejongcampus.shop.application.service.AdminShopService;
import com.twinfang.sejongcampus.shop.core.AdminShopState;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.data.web.PagedModel;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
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

@RestController
@RequestMapping("/api/admin/shops")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.SHOP)
public class AdminShopController {

  private final AdminShopService shopService;
  private final AdminAuthService adminAuthService;
  private final FileDownload fileDownload;

  @GetMapping("/areas")
  public List<ShopAreaResponse> getAreas() {
    return shopService.getAreas();
  }

  @PostMapping("/areas")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void createArea(@Valid @RequestBody ShopAreaRequest request, @AuthenticationPrincipal Jwt jwt) {
    shopService.createArea(request, name(jwt));
  }

  @PutMapping("/areas/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void updateArea(@PathVariable UUID id, @Valid @RequestBody ShopAreaRequest request, @AuthenticationPrincipal Jwt jwt) {
    shopService.updateArea(id, request, name(jwt));
  }

  @GetMapping
  public PagedModel<AdminShopResponse> search(@RequestParam(defaultValue = "") String query, @RequestParam(required = false) UUID areaId,
      @RequestParam(required = false) AdminShopState state, @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(shopService.search(query, areaId, state, page, size));
  }

  @GetMapping("/{id}")
  public AdminShopDetailResponse getShop(@PathVariable UUID id) {
    return shopService.getShop(id);
  }

  @GetMapping("/requests")
  public PagedModel<AdminShopRequestResponse> getRequests(@RequestParam(defaultValue = "true") boolean open, @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(shopService.getRequests(open, page, size));
  }

  @PutMapping("/requests/{id}/close")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void closeRequest(@PathVariable UUID id, @Valid @RequestBody ShopHiddenRequest request, @AuthenticationPrincipal Jwt jwt) {
    shopService.closeRequest(id, request.reason(), name(jwt));
  }

  /** 추천을 기다리지 않고 추천 맛집으로 등록한다 */
  @PutMapping("/{id}/listed")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void list(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    shopService.list(id, name(jwt));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@PathVariable UUID id, @Valid @RequestBody AdminShopRequest request, @AuthenticationPrincipal Jwt jwt) {
    shopService.update(id, request, name(jwt));
  }

  @PutMapping("/{id}/hidden")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void setHidden(@PathVariable UUID id, @Valid @RequestBody ShopHiddenRequest request, @AuthenticationPrincipal Jwt jwt) {
    shopService.setHidden(id, request.reason(), name(jwt));
  }

  @PutMapping("/{id}/reports")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void handleReports(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    shopService.handleReports(id, name(jwt));
  }

  @GetMapping("/deals")
  public List<ShopDealResponse> getDeals() {
    return shopService.getDeals();
  }

  @PostMapping(value = "/deals/photos", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @ResponseStatus(HttpStatus.CREATED)
  public FileResponse uploadPhoto(@RequestParam MultipartFile file) {
    return shopService.uploadPhoto(file);
  }

  @PostMapping("/deals")
  @ResponseStatus(HttpStatus.CREATED)
  public CreatedResponse createDeal(@Valid @RequestBody AdminShopDealRequest request, @AuthenticationPrincipal Jwt jwt) {
    return new CreatedResponse(shopService.createDeal(request.accountId(), request.deal(), name(jwt)));
  }

  @PutMapping("/deals/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void updateDeal(@PathVariable UUID id, @Valid @RequestBody ShopDealRequest request, @AuthenticationPrincipal Jwt jwt) {
    shopService.updateDeal(id, request, name(jwt));
  }

  @PutMapping("/deals/{id}/hidden")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void setDealHidden(@PathVariable UUID id, @Valid @RequestBody ShopHiddenRequest request, @AuthenticationPrincipal Jwt jwt) {
    shopService.setDealHidden(id, request.reason(), name(jwt));
  }

  @GetMapping("/reports")
  public PagedModel<ShopReportResponse> getReports(@RequestParam(defaultValue = "true") boolean open, @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(shopService.getReports(open, page, size));
  }

  @PutMapping("/reviews/{id}/hidden")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void setReviewHidden(@PathVariable UUID id, @Valid @RequestBody ShopHiddenRequest request, @AuthenticationPrincipal Jwt jwt) {
    shopService.setReviewHidden(id, request.reason(), name(jwt));
  }

  @PutMapping("/reviews/{id}/reports")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void dismissReviewReports(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    shopService.dismissReviewReports(id, name(jwt));
  }

  @GetMapping("/reviews/{id}/photos/{photoId}")
  public ResponseEntity<Resource> getReviewPhoto(@PathVariable UUID id, @PathVariable UUID photoId) {
    return fileDownload.respond(shopService.getReviewPhoto(id, photoId), CacheControl.noStore());
  }

  private String name(Jwt jwt) {
    return adminAuthService.displayName(jwt.getSubject());
  }
}
