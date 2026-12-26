package com.twinfang.sejongcampus.promotion.application.service;

import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.GifticonRepository;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionEntryRepository;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionWinnerRepository;
import java.time.Duration;
import java.time.Instant;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 받는 기한이 지나고 30일이 지나면 응모 기록과 누가 받았는지를 지운다. 기프티콘은 쓸 수 있는 날까지 지난 뒤에 지운다 */
@Component
@RequiredArgsConstructor
class PromotionCleaner {

  private static final Duration KEEP = Duration.ofDays(30);

  private final PromotionEntryRepository entryRepository;
  private final PromotionWinnerRepository winnerRepository;
  private final GifticonRepository gifticonRepository;
  private final FileService fileService;

  @Scheduled(initialDelayString = "PT1M", fixedDelayString = "PT1H")
  @Transactional
  public void clean() {
    Instant before = Instant.now().minus(KEEP);
    entryRepository.deleteOld(before);
    winnerRepository.eraseOld(before);
    gifticonRepository.eraseOld(before).forEach(id -> fileService.deleteAll(FilePurpose.GIFTICON_IMAGE, id, false));
  }
}
