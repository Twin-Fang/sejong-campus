package com.twinfang.sejongcampus.showcase.application.dto.response;

import java.util.List;
import java.util.UUID;

/** ad는 지금 보여 줄 광고 하나이고, 없으면 null이다 */
public record ShowcaseListResponse(RunningAd ad, List<ShowcaseResponse> showcases) {

  public record RunningAd(UUID id, ShowcaseResponse showcase) {

  }
}
