package com.twinfang.sejongcampus.admin.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.request.SettingRollbackRequest;
import com.twinfang.sejongcampus.admin.application.dto.request.SettingUpdateRequest;
import com.twinfang.sejongcampus.admin.application.dto.response.SettingHistoryResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.SettingResponse;
import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.application.service.SettingService;
import jakarta.validation.Valid;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/settings")
@RequiredArgsConstructor
public class AdminSettingController {

  private final SettingService settingService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public List<SettingResponse> getSettings() {
    return settingService.getSettings();
  }

  @PutMapping("/{key}")
  public SettingResponse update(@PathVariable String key, @Valid @RequestBody SettingUpdateRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return settingService.update(key, request.value(), adminAuthService.displayName(jwt.getSubject()));
  }

  @GetMapping("/{key}/history")
  public List<SettingHistoryResponse> getHistory(@PathVariable String key) {
    return settingService.getHistory(key);
  }

  @PostMapping("/{key}/rollback")
  public SettingResponse rollback(@PathVariable String key, @Valid @RequestBody SettingRollbackRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return settingService.rollback(key, request.historyId(), adminAuthService.displayName(jwt.getSubject()));
  }
}
