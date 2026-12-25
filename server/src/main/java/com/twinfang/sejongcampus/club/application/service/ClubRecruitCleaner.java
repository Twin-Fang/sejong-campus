package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRecruitApplicationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 보관 기간이 지난 지원서를 지운다. 기간은 개인정보 처리방침에도 적혀 있다 */
@Component
@RequiredArgsConstructor
class ClubRecruitCleaner {

  private static final int KEEP_DAYS = 180;

  private final ClubRecruitApplicationRepository applicationRepository;

  @Scheduled(initialDelayString = "PT1M", fixedDelayString = "PT1H")
  @Transactional
  public void clean() {
    applicationRepository.deleteExpired(KEEP_DAYS);
  }
}
