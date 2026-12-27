package com.twinfang.sejongcampus.studentnews.application.service;

import com.twinfang.sejongcampus.file.infrastructure.repository.StoredFileRepository;
import com.twinfang.sejongcampus.studentnews.infrastructure.repository.StudentNewsRepository;
import java.time.Duration;
import java.time.Instant;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 소식을 포스터까지 되돌릴 수 없게 지운다 */
@Component
@RequiredArgsConstructor
public class StudentNewsCleaner {

  static final Duration KEEP = Duration.ofDays(90);

  private final StudentNewsRepository newsRepository;
  private final StoredFileRepository storedFileRepository;

  /** 지운 지 90일이 지난 것 */
  @Scheduled(initialDelayString = "PT1M", fixedDelayString = "PT1H")
  @Transactional
  public void clean() {
    newsRepository.findDeletedBefore(Instant.now().minus(KEEP)).forEach(this::purge);
  }

  /** 회원을 지우기 전에 부른다. 동아리나 단체의 이름으로 올린 소식은 남고 올린 회원만 비워진다 */
  @Transactional
  public void deletePersonal(UUID memberId) {
    newsRepository.findPersonal(memberId).forEach(this::purge);
  }

  void purge(UUID id) {
    newsRepository.purge(id);
    storedFileRepository.deleteForGood(id);
  }
}
