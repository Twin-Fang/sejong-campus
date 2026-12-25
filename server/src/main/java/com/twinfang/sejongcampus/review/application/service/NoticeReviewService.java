package com.twinfang.sejongcampus.review.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import com.twinfang.sejongcampus.review.application.dto.response.NoticeReviewResponse;
import com.twinfang.sejongcampus.review.application.dto.response.NoticeReviewResponse.ReviewNotice;
import com.twinfang.sejongcampus.review.core.ReviewStatus;
import com.twinfang.sejongcampus.review.core.ReviewType;
import com.twinfang.sejongcampus.review.infrastructure.entity.NoticeReview;
import com.twinfang.sejongcampus.review.infrastructure.repository.NoticeReviewRepository;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class NoticeReviewService {

  private final ReviewFinder reviewFinder;
  private final NoticeReviewRepository noticeReviewRepository;
  private final NoticeRepository noticeRepository;
  private final AdminActionRepository adminActionRepository;

  public Page<NoticeReviewResponse> getReviews(ReviewStatus status, int page, int size) {
    Pageable pageable = PageRequest.of(page, size);
    return status == ReviewStatus.OPEN ? getOpenReviews(pageable) : getHandledReviews(status, pageable);
  }

  @Transactional
  public NoticeReviewResponse changeStatus(UUID id, ReviewStatus status, String adminName) {
    NoticeReviewResponse review = reviewFinder.findAll().stream()
        .filter(open -> open.id().equals(id))
        .findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    List<UUID> noticeIds = review.notices().stream().map(ReviewNotice::id).toList();
    NoticeReview saved = noticeReviewRepository.save(
        new NoticeReview(id, review.type(), status, noticeIds, review.createdAt(), Instant.now(), adminName));
    // 분야와 기간은 공지를 고칠 때 이미 기록이 남는다. 화면이 고치기와 이 처리를 한 번에 부르므로 두 줄이 되지 않게 한다
    if (status == ReviewStatus.DISMISSED || review.type() == ReviewType.SCHEDULE_CONFLICT) {
      adminActionRepository.insert(adminName, AdminActionType.valueOf("NOTICE_REVIEW_" + status), review.notices().getFirst().title());
    }
    return NoticeReviewResponse.handled(saved, noticeRepository.findAllById(noticeIds));
  }

  private Page<NoticeReviewResponse> getOpenReviews(Pageable pageable) {
    Set<UUID> handledIds = noticeReviewRepository.findHandledIds();
    List<NoticeReviewResponse> reviews = reviewFinder.findAll().stream().filter(review -> !handledIds.contains(review.id())).toList();
    return new PageImpl<>(reviews.stream().skip(pageable.getOffset()).limit(pageable.getPageSize()).toList(), pageable, reviews.size());
  }

  private Page<NoticeReviewResponse> getHandledReviews(ReviewStatus status, Pageable pageable) {
    Page<NoticeReview> reviews = noticeReviewRepository.findByStatusOrderByHandledAtDescId(status, pageable);
    Map<UUID, Notice> notices = noticeRepository.findAllById(reviews.stream().flatMap(review -> review.getNoticeIds().stream()).distinct().toList())
        .stream().collect(Collectors.toMap(Notice::getId, Function.identity()));
    return reviews.map(review -> NoticeReviewResponse.handled(review,
        review.getNoticeIds().stream().map(notices::get).filter(Objects::nonNull).toList()));
  }
}
