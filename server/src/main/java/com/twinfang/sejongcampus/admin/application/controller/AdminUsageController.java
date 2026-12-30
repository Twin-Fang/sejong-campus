package com.twinfang.sejongcampus.admin.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.response.UsageResponse;
import com.twinfang.sejongcampus.admin.application.service.UsageService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/usage")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.USAGE)
public class AdminUsageController {

  private final UsageService usageService;

  @GetMapping
  public UsageResponse getUsage(@RequestParam(defaultValue = "7") @Min(1) @Max(90) int days) {
    return usageService.getUsage(days);
  }
}
