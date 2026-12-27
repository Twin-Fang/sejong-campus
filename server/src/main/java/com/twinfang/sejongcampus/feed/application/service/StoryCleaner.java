package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 지난 스토리를 지운다. 사진은 FileCleaner가 저장소에서 지운다 */
@Component
@RequiredArgsConstructor
class StoryCleaner {

  private final StoryRepository storyRepository;

  @Scheduled(initialDelayString = "PT30S", fixedDelayString = "PT1H")
  @Transactional
  public void clean() {
    storyRepository.deleteOld();
  }
}
