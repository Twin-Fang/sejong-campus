package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.event.infrastructure.repository.EntryEventRepository;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryRepository;
import java.time.Duration;
import java.time.Instant;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 행사가 끝나고 30일이 지나면 누가 신청했는지를 지운다. 몇 명이 받았는지는 남는다 */
@Component
@RequiredArgsConstructor
class EntryCleaner {

  private static final Duration KEEP = Duration.ofDays(30);

  private final EntryRepository entryRepository;
  private final EntryEventRepository eventRepository;

  @Scheduled(initialDelayString = "PT1M", fixedDelayString = "PT1H")
  @Transactional
  public void clean() {
    entryRepository.clearOldMembers(Instant.now().minus(KEEP));
    eventRepository.deleteOldAlarms();
  }
}
