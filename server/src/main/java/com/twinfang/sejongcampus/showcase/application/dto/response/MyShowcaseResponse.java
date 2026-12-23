package com.twinfang.sejongcampus.showcase.application.dto.response;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.showcase.core.ShowcaseStatus;
import com.twinfang.sejongcampus.showcase.infrastructure.entity.Showcase;
import java.time.Instant;

public record MyShowcaseResponse(ShowcaseResponse showcase, ShowcaseStatus status, String rejectReason, Instant createdAt) {

  public static MyShowcaseResponse of(Showcase showcase, FileResponse image) {
    return new MyShowcaseResponse(ShowcaseResponse.of(showcase, image), showcase.getStatus(),
        showcase.getRejectReason(), showcase.getCreatedAt());
  }
}
