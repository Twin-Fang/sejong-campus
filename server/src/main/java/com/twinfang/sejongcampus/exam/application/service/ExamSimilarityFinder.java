package com.twinfang.sejongcampus.exam.application.service;

import com.twinfang.sejongcampus.exam.core.ExamPageHash;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamReuploadRepository;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamReuploadRepository.PendingFile;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamReuploadRepository.StoredPage;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.io.IOException;
import java.util.List;
import java.util.concurrent.atomic.AtomicBoolean;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Async;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** 올라온 족보를 다른 학생의 족보와 하나씩 비교한다. 올리기가 느려지지 않게 나중에 하고, 비슷해도 막지 않고 관리자에게만 보인다 */
@Slf4j
@Component
@RequiredArgsConstructor
public class ExamSimilarityFinder {

  private final ExamReuploadRepository reuploadRepository;
  private final ExamPageHasher pageHasher;
  private final FileService fileService;
  private final AtomicBoolean comparing = new AtomicBoolean();

  // 쪽을 그리는 동안 다른 예약 작업이 밀리지 않게 따로 돌고, 오래 걸리면 다음 차례를 건너뛰어 한 번에 하나만 비교한다
  @Async
  @Scheduled(initialDelayString = "PT1M", fixedDelayString = "PT10S")
  public void compareNext() {
    if (!comparing.compareAndSet(false, true)) {
      return;
    }
    try {
      reuploadRepository.claimFile().ifPresent(this::compare);
    } finally {
      comparing.set(false);
    }
  }

  private void compare(PendingFile pending) {
    try {
      StoredFile file = fileService.getAttached(FilePurpose.EXAM_MATERIAL, pending.materialId(), pending.id());
      List<ExamPageHash> pages = pageHasher.hash(file.getFileType(), fileService.load(file).getFile());
      reuploadRepository.savePages(pending.id(), pages);
      reuploadRepository.findEarlierPages(pending.materialId()).forEach((sourceId, others) -> {
        List<ExamPageHash> similar = pages.stream().filter(page -> others.stream().anyMatch(other -> page.isSimilar(other.hash()))).toList();
        if (!similar.isEmpty()) {
          ExamPageHash first = similar.getFirst();
          reuploadRepository.addSimilarity(pending.materialId(), sourceId, similar.size(), new StoredPage(pending.id(), first),
              others.stream().filter(other -> first.isSimilar(other.hash())).findFirst().orElseThrow());
        }
      });
    } catch (IOException | RuntimeException e) {
      log.warn("족보 내용을 비교하지 못했습니다: 파일 {}, {}", pending.id(), e.getClass().getSimpleName());
    }
  }
}
