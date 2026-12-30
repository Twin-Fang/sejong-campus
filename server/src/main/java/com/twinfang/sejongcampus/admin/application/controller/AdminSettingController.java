package com.twinfang.sejongcampus.admin.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.request.SettingRollbackRequest;
import com.twinfang.sejongcampus.admin.application.dto.request.SettingUpdateRequest;
import com.twinfang.sejongcampus.admin.application.dto.response.SettingHistoryResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.SettingResponse;
import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.AdminArea;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.appadmin.application.service.AppAdminSettingService;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import jakarta.validation.Valid;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/settings")
@RequiredArgsConstructor
@AdminAccess(AdminArea.APP)
public class AdminSettingController {

  private final SettingService settingService;
  private final AppAdminSettingService appAdminSettingService;

  @GetMapping
  public List<SettingResponse> getSettings(@RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin) {
    return admin.canDoEverything() ? settingService.getSettings() : appAdminSettingService.getSettings().settings();
  }

  @PutMapping("/{key}")
  public SettingResponse update(@PathVariable String key, @Valid @RequestBody SettingUpdateRequest request,
      @RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin) {
    requireAllowed(key, admin);
    return settingService.update(key, request.value(), admin.name());
  }

  @GetMapping("/{key}/history")
  public List<SettingHistoryResponse> getHistory(@PathVariable String key, @RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin) {
    requireAllowed(key, admin);
    return settingService.getHistory(key);
  }

  @PostMapping("/{key}/rollback")
  public SettingResponse rollback(@PathVariable String key, @Valid @RequestBody SettingRollbackRequest request,
      @RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin) {
    requireAllowed(key, admin);
    return settingService.rollback(key, request.historyId(), admin.name());
  }

  // API 키와 가격 같은 나머지 설정은 최고 관리자만 다룬다
  private void requireAllowed(String key, CurrentAdmin admin) {
    if (!admin.canDoEverything() && !AppAdminSettingService.isAllowed(key)) {
      throw new CustomException(ErrorCode.ADMIN_NO_PERMISSION);
    }
  }
}
