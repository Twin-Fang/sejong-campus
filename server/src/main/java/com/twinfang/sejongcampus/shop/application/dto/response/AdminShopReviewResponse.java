package com.twinfang.sejongcampus.shop.application.dto.response;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.shop.core.ShopMood;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** writer는 이름을 가렸어도 실제로 쓴 학생이다. deletedAt은 학생이 지운 때다 */
public record AdminShopReviewResponse(UUID id, AdminShopResponse.Person writer, AuthorDisplay authorDisplay, String content, String menu, List<ShopMood> moods,
    List<FileResponse> files, int openReports, String hiddenReason, Instant deletedAt, Instant createdAt) {

  public AdminShopReviewResponse withFiles(List<FileResponse> files) {
    return new AdminShopReviewResponse(id, writer, authorDisplay, content, menu, moods, files, openReports, hiddenReason, deletedAt, createdAt);
  }
}
