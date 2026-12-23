package com.twinfang.sejongcampus.showcase.application.dto.response;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.showcase.core.ShowcaseCategory;
import com.twinfang.sejongcampus.showcase.infrastructure.entity.Showcase;
import java.util.UUID;

/** image는 올린 이미지가 없으면 null이다 */
public record ShowcaseResponse(UUID id, String name, String summary, String description, ShowcaseCategory category, String maker,
    String webUrl, String appUrl, String color, FileResponse image) {

  public static ShowcaseResponse of(Showcase showcase, FileResponse image) {
    return new ShowcaseResponse(showcase.getId(), showcase.getName(), showcase.getSummary(), showcase.getDescription(),
        showcase.getCategory(), showcase.getMaker(), showcase.getWebUrl(), showcase.getAppUrl(), showcase.getColor(), image);
  }
}
