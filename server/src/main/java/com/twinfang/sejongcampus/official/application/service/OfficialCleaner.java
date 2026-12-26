package com.twinfang.sejongcampus.official.application.service;

import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** 지운 지 90일이 지난 계정의 글을 완전히 지운다 */
@Component
@RequiredArgsConstructor
class OfficialCleaner {

  private final AdminOfficialService adminOfficialService;

  @Scheduled(initialDelayString = "PT1M", fixedDelayString = "PT1H")
  public void clean() {
    adminOfficialService.purgeExpired();
  }
}
