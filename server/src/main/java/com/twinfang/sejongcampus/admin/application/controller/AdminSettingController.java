package com.twinfang.sejongcampus.admin.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.request.SettingUpdateRequest;
import com.twinfang.sejongcampus.admin.application.dto.response.SettingResponse;
import com.twinfang.sejongcampus.admin.application.service.SettingService;
import jakarta.validation.Valid;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/settings")
@RequiredArgsConstructor
public class AdminSettingController {

  private final SettingService settingService;

  @GetMapping
  public List<SettingResponse> getSettings() {
    return settingService.getSettings();
  }

  @PutMapping("/{key}")
  public SettingResponse update(@PathVariable String key, @Valid @RequestBody SettingUpdateRequest request,
      @AuthenticationPrincipal Jwt jwt) {
    return settingService.update(key, request.value(), jwt.getSubject());
  }
}
