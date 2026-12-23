package com.twinfang.sejongcampus.app.application.controller;

import com.twinfang.sejongcampus.app.application.dto.response.AppStatusResponse;
import com.twinfang.sejongcampus.app.application.service.AppStatusService;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/app")
@RequiredArgsConstructor
public class AppStatusController {

  private final AppStatusService appStatusService;

  @GetMapping("/status")
  public AppStatusResponse getStatus() {
    return appStatusService.getStatus();
  }
}
