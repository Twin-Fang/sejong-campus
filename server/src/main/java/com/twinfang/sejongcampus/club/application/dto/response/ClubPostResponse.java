package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.ClubApplyType;
import com.twinfang.sejongcampus.club.core.ClubPostType;
import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import com.twinfang.sejongcampus.club.core.RecruitStatus;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubPost;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/** 모집 상태와 applyType은 모집 글에만 있고, questions는 applyType이 IN_APP일 때만 있다 */
public record ClubPostResponse(UUID id, ClubPostType type, String title, String content, LocalDate startsOn, LocalDate endsOn,
    RecruitStatus recruitStatus, String target, String applyMethod, String linkUrl, FileResponse image, boolean hidden, Instant createdAt,
    ClubApplyType applyType, List<RecruitQuestion> questions) {

  public static ClubPostResponse of(ClubPost post, FileResponse image, LocalDate today) {
    RecruitStatus status = post.getType() == ClubPostType.RECRUIT ? RecruitStatus.of(post.getStartsOn(), post.getEndsOn(), today) : null;
    return new ClubPostResponse(post.getId(), post.getType(), post.getTitle(), post.getContent(), post.getStartsOn(), post.getEndsOn(),
        status, post.getTarget(), post.getApplyMethod(), post.getLinkUrl(), image, post.getHiddenAt() != null, post.getCreatedAt(),
        applyTypeOf(post), post.getApplyQuestions());
  }

  private static ClubApplyType applyTypeOf(ClubPost post) {
    if (post.getType() != ClubPostType.RECRUIT) {
      return null;
    }
    return post.isInApp() ? ClubApplyType.IN_APP : post.getLinkUrl() != null ? ClubApplyType.LINK : ClubApplyType.TEXT;
  }
}
