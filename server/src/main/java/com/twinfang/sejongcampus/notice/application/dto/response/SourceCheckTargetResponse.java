package com.twinfang.sejongcampus.notice.application.dto.response;

import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.util.UUID;

public record SourceCheckTargetResponse(UUID id, String url) {

  public static SourceCheckTargetResponse from(Notice notice) {
    return new SourceCheckTargetResponse(notice.getId(), notice.getUrl());
  }
}
