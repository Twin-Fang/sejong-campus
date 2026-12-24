package com.twinfang.sejongcampus.admin.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.response.DashboardResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.PendingResponse;
import com.twinfang.sejongcampus.admin.application.service.DashboardService;
import com.twinfang.sejongcampus.admin.application.service.PendingService;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/dashboard")
@RequiredArgsConstructor
public class AdminDashboardController {

  private final DashboardService dashboardService;
  private final PendingService pendingService;

  @GetMapping
  public DashboardResponse getDashboard() {
    return dashboardService.getDashboard();
  }

  @GetMapping("/pending")
  public PendingResponse getPending() {
    return pendingService.getPending();
  }
}
