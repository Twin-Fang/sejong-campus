package com.twinfang.sejongcampus.review.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.review.core.ReviewStatus;
import com.twinfang.sejongcampus.review.core.ReviewType;
import com.twinfang.sejongcampus.review.infrastructure.entity.NoticeReview;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

// suggestion과 evidence는 미처리인 DATE, CATEGORY에만 있다. evidence는 AI가 근거로 본 원문 문장이다
public record NoticeReviewResponse(UUID id, ReviewType type, ReviewStatus status, List<ReviewNotice> notices, Suggestion suggestion,
    String evidence, Instant createdAt, Instant handledAt, String handledBy) {

  public record Suggestion(Interest category, LocalDate applyStart, LocalDate applyEnd) {
  }

  public record ReviewNotice(UUID id, String source, String title, Interest category, LocalDate publishedAt, LocalDate applyStart,
      LocalDate applyEnd, String url) {

    public static ReviewNotice from(Notice notice) {
      return new ReviewNotice(notice.getId(), notice.getSource(), notice.getTitle(), notice.getCategory(), notice.getPublishedAt(),
          notice.getApplyStart(), notice.getApplyEnd(), notice.getUrl());
    }
  }

  public static NoticeReviewResponse handled(NoticeReview review, List<Notice> notices) {
    return new NoticeReviewResponse(review.getId(), review.getType(), review.getStatus(), notices.stream().map(ReviewNotice::from).toList(),
        null, null, review.getCreatedAt(), review.getHandledAt(), review.getHandledBy());
  }
}
