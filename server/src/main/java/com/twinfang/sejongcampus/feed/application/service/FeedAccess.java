package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository.Author;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 피드의 모든 기능이 먼저 지나는 확인. 볼 수 없는 것과 없는 것을 구분해 알리지 않는다 */
@Component
@RequiredArgsConstructor
class FeedAccess {

  private final FeedTargetRepository targetRepository;

  Author requireVisible(FeedTarget target, UUID id, UUID viewerId) {
    return targetRepository.findVisibleAuthor(target, id, viewerId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  /** 내가 올렸거나 내가 맡은 단체가 올린 것 */
  Author requireMine(FeedTarget target, UUID id, UUID memberId) {
    Author author = requireVisible(target, id, memberId);
    if (!author.mine()) {
      throw new CustomException(ErrorCode.FORBIDDEN);
    }
    return author;
  }

  Author requireOthers(FeedTarget target, UUID id, UUID memberId) {
    Author author = requireVisible(target, id, memberId);
    if (author.mine()) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    return author;
  }
}
