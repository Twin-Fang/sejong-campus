package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityTargetRepository;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

// 좋아요를 받은 학생에게 크레딧을 준다. 같은 학생이 같은 글에 다시 눌러도 한 번만 준다
@Component
@RequiredArgsConstructor
public class CommunityLikeReward {

  private final CommunityTargetRepository targetRepository;
  private final CreditService creditService;

  // 익명으로 쓴 글일 수 있어 내역에 어떤 글인지 적지 않는다
  public void give(CommunityTarget target, UUID id, UUID likerId) {
    targetRepository.findVisibleAuthor(target, id, likerId)
        .map(CommunityTargetRepository.Author::memberId)
        .filter(authorId -> !authorId.equals(likerId))
        .ifPresent(authorId -> creditService.reward(authorId, CreditHistoryType.LIKE,
            "like:" + target.name().toLowerCase() + ":" + id + ":" + likerId, null));
  }
}
