package com.twinfang.sejongcampus.file.application.service;

import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.file.infrastructure.repository.StoredFileRepository;
import com.twinfang.sejongcampus.file.infrastructure.storage.FileStorage;
import java.io.IOException;
import java.time.Duration;
import java.time.Instant;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Limit;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 지우기로 한 파일과, 올리기만 하고 하루가 지나도록 쓰지 않은 파일을 저장소에서 지운다. DB의 기록은 남긴다 */
@Slf4j
@Component
@RequiredArgsConstructor
public class FileCleaner {

  private static final Duration UNUSED_LIFETIME = Duration.ofDays(1);
  private static final Limit BATCH = Limit.of(500);

  private final StoredFileRepository fileRepository;
  private final FileStorage fileStorage;

  @Scheduled(initialDelayString = "PT1M", fixedDelayString = "PT1H")
  @Transactional
  public void clean() {
    fileRepository.findPurgeable(Instant.now().minus(UNUSED_LIFETIME), BATCH).forEach(this::purge);
  }

  private void purge(StoredFile file) {
    try {
      fileStorage.delete(file.getStorageKey());
      file.purge();
    } catch (IOException e) {
      // 다음 차례에 다시 지운다
      log.error("파일을 지우지 못했습니다: {}", file.getStorageKey(), e);
    }
  }
}
