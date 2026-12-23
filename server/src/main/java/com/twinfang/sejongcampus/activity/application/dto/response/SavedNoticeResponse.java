package com.twinfang.sejongcampus.activity.application.dto.response;

import com.twinfang.sejongcampus.activity.infrastructure.entity.SavedNotice;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import java.time.Instant;

public record SavedNoticeResponse(NoticeSummaryResponse notice, Instant savedAt) {

  public static SavedNoticeResponse from(SavedNotice savedNotice) {
    return new SavedNoticeResponse(NoticeSummaryResponse.from(savedNotice.getNotice()), savedNotice.getSavedAt());
  }
}
