package com.twinfang.sejongcampus.showcase.application.dto.response;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.showcase.core.ShowcaseStatus;
import com.twinfang.sejongcampus.showcase.infrastructure.entity.Showcase;
import com.twinfang.sejongcampus.showcase.infrastructure.entity.ShowcaseAd;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public record AdminShowcaseResponse(ShowcaseResponse showcase, ShowcaseStatus status, String rejectReason, long version,
    Instant createdAt, Instant handledAt, String handledBy, Instant deletedAt, List<Ad> ads) {

  public static AdminShowcaseResponse of(Showcase showcase, FileResponse image, List<ShowcaseAd> ads) {
    return new AdminShowcaseResponse(ShowcaseResponse.of(showcase, image), showcase.getStatus(),
        showcase.getRejectReason(), showcase.getVersion(), showcase.getCreatedAt(), showcase.getHandledAt(), showcase.getHandledBy(),
        showcase.getDeletedAt(),
        ads.stream().map(Ad::from).toList());
  }

  public record Ad(UUID id, LocalDate startsOn, LocalDate endsOn, long impressionCount, long clickCount, String createdBy) {

    public static Ad from(ShowcaseAd ad) {
      return new Ad(ad.getId(), ad.getStartsOn(), ad.getEndsOn(), ad.getImpressionCount(), ad.getClickCount(), ad.getCreatedBy());
    }
  }
}
