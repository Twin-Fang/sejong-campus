package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.infrastructure.repository.ClubJoinRequestRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRecruitApplicationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 보관 기간이 지난 지원서와 거절된 가입 신청을 지운다. 기간은 개인정보 처리방침에도 적혀 있다 */
@Component
@RequiredArgsConstructor
class ClubRecruitCleaner {

  private static final int KEEP_DAYS = 180;
  private static final int REJECTED_JOIN_KEEP_DAYS = 90;

  private final ClubRecruitApplicationRepository applicationRepository;
  private final ClubJoinRequestRepository joinRequestRepository;

  @Scheduled(initialDelayString = "PT1M", fixedDelayString = "PT1H")
  @Transactional
  public void clean() {
    applicationRepository.deleteExpired(KEEP_DAYS);
    joinRequestRepository.deleteRejected(REJECTED_JOIN_KEEP_DAYS);
  }
}
