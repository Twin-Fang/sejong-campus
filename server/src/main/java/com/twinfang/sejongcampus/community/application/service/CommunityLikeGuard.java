package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityTargetRepository;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

// 내가 쓴 글과 댓글에는 좋아요를 누를 수 없다
@Component
@RequiredArgsConstructor
public class CommunityLikeGuard {

  private final CommunityTargetRepository targetRepository;

  public void requireOthers(CommunityTarget target, UUID id, UUID likerId) {
    if (targetRepository.findVisibleAuthor(target, id, likerId).filter(author -> likerId.equals(author.memberId())).isPresent()) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
  }
}
