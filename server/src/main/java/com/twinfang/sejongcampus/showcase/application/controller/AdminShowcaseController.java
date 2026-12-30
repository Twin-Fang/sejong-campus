package com.twinfang.sejongcampus.showcase.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.showcase.application.dto.request.ShowcaseAdRequest;
import com.twinfang.sejongcampus.showcase.application.dto.request.ShowcaseStatusRequest;
import com.twinfang.sejongcampus.showcase.application.dto.response.AdminShowcaseResponse;
import com.twinfang.sejongcampus.showcase.application.service.AdminShowcaseService;
import com.twinfang.sejongcampus.showcase.core.ShowcaseStatus;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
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

@RestController
@RequestMapping("/api/admin/showcases")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.SHOWCASE)
public class AdminShowcaseController {

  private final AdminShowcaseService adminShowcaseService;
  private final AdminAuthService adminAuthService;

  /** deleted면 status와 상관없이 학생이 지운 것만 준다 */
  @GetMapping
  public PagedModel<AdminShowcaseResponse> getShowcases(
      @RequestParam(defaultValue = "PENDING") ShowcaseStatus status,
      @RequestParam(defaultValue = "false") boolean deleted,
      @RequestParam(defaultValue = "0") @Min(0) int page,
      @RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
    return new PagedModel<>(deleted ? adminShowcaseService.getDeleted(page, size) : adminShowcaseService.getShowcases(status, page, size));
  }

  @PutMapping("/{id}/status")
  public AdminShowcaseResponse changeStatus(@PathVariable UUID id, @Valid @RequestBody ShowcaseStatusRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return adminShowcaseService.changeStatus(id, request, adminAuthService.displayName(jwt.getSubject()));
  }

  @PostMapping("/{id}/ads")
  @ResponseStatus(HttpStatus.CREATED)
  public AdminShowcaseResponse.Ad createAd(@PathVariable UUID id, @Valid @RequestBody ShowcaseAdRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return adminShowcaseService.createAd(id, request, adminAuthService.displayName(jwt.getSubject()));
  }

  @PutMapping("/ads/{adId}")
  public AdminShowcaseResponse.Ad updateAd(@PathVariable UUID adId, @Valid @RequestBody ShowcaseAdRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return adminShowcaseService.updateAd(adId, request, adminAuthService.displayName(jwt.getSubject()));
  }

  @DeleteMapping("/ads/{adId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deleteAd(@PathVariable UUID adId, @AuthenticationPrincipal Jwt jwt) {
    adminShowcaseService.deleteAd(adId, adminAuthService.displayName(jwt.getSubject()));
  }
}
