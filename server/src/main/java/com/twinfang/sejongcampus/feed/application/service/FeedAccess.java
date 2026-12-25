package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 피드의 모든 기능이 먼저 지나는 확인. 볼 수 없는 것과 없는 것을 구분해 알리지 않는다 */
@Component
@RequiredArgsConstructor
class FeedAccess {

  private final FeedTargetRepository targetRepository;

  /** 볼 수 있으면 올린 학생의 id를 준다 */
  UUID requireVisible(FeedTarget target, UUID id, UUID viewerId) {
    return targetRepository.findVisibleAuthor(target, id, viewerId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  void requireMine(FeedTarget target, UUID id, UUID memberId) {
    if (!requireVisible(target, id, memberId).equals(memberId)) {
      throw new CustomException(ErrorCode.FORBIDDEN);
    }
  }

  UUID requireOthers(FeedTarget target, UUID id, UUID memberId) {
    UUID authorId = requireVisible(target, id, memberId);
    if (authorId.equals(memberId)) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    return authorId;
  }
}
