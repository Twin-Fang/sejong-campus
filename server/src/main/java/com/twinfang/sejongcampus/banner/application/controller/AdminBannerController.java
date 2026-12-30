package com.twinfang.sejongcampus.banner.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.banner.application.dto.request.BannerRequest;
import com.twinfang.sejongcampus.banner.application.dto.response.AdminBannerResponse;
import com.twinfang.sejongcampus.banner.application.service.BannerService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/admin/banners")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.BANNER)
public class AdminBannerController {

  private final BannerService bannerService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public List<AdminBannerResponse> getBanners() {
    return bannerService.getAll();
  }

  @PostMapping(consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void create(@Valid @RequestPart BannerRequest banner, @RequestPart(required = false) MultipartFile file, @AuthenticationPrincipal Jwt jwt) {
    bannerService.create(banner, file, adminAuthService.displayName(jwt.getSubject()));
  }

  @PostMapping("/{id}/take-down")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void takeDown(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    bannerService.takeDown(id, adminAuthService.displayName(jwt.getSubject()));
  }
}
