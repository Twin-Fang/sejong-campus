package com.twinfang.sejongcampus.popup.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.popup.application.dto.response.AdminPopupNoticeResponse;
import com.twinfang.sejongcampus.popup.application.dto.request.PopupNoticeRequest;
import com.twinfang.sejongcampus.popup.application.service.PopupNoticeService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/popup-notices")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.POPUP_NOTICE)
public class AdminPopupNoticeController {

  private final PopupNoticeService popupNoticeService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public List<AdminPopupNoticeResponse> getNotices() {
    return popupNoticeService.getNotices();
  }

  @PostMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void create(@Valid @RequestBody PopupNoticeRequest request, @AuthenticationPrincipal Jwt jwt) {
    popupNoticeService.create(request, adminAuthService.displayName(jwt.getSubject()));
  }

  @PutMapping("/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void update(@PathVariable UUID id, @Valid @RequestBody PopupNoticeRequest request, @AuthenticationPrincipal Jwt jwt) {
    popupNoticeService.update(id, request, adminAuthService.displayName(jwt.getSubject()));
  }
}
