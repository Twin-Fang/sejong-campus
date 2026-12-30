package com.twinfang.sejongcampus.admin.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.request.SettingRollbackRequest;
import com.twinfang.sejongcampus.admin.application.dto.request.SettingUpdateRequest;
import com.twinfang.sejongcampus.admin.application.dto.response.SettingHistoryResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.SettingResponse;
import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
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
@AdminAccess({AdminPermission.APP_MAINTENANCE, AdminPermission.APP_VERSION, AdminPermission.DAILY_ANSWERS, AdminPermission.SHOP})
public class AdminSettingController {

  private final SettingService settingService;

  @GetMapping
  public List<SettingResponse> getSettings(@RequestAttribute(CurrentAdmin.ATTRIBUTE) CurrentAdmin admin) {
    return settingService.getSettings().stream().filter(setting -> AppAdminSettingService.canChange(admin, setting.key())).toList();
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

  private void requireAllowed(String key, CurrentAdmin admin) {
    if (!AppAdminSettingService.canChange(admin, key)) {
      throw new CustomException(ErrorCode.ADMIN_NO_PERMISSION);
    }
  }
}
