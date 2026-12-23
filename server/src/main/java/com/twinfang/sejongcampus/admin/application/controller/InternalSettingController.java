package com.twinfang.sejongcampus.admin.application.controller;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

// 워커 전용. 비밀 값의 원래 값이 나가므로 /api/internal 밖으로 옮기지 않는다
@RestController
@RequestMapping("/api/internal/settings")
@RequiredArgsConstructor
public class InternalSettingController {

  private final SettingService settingService;

  @GetMapping
  public Map<String, String> getStoredValues() {
    return settingService.getStoredValues();
  }
}
