package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.core.ClubJoinClosedBy;
import com.twinfang.sejongcampus.club.core.ClubPostType;
import com.twinfang.sejongcampus.club.core.RecruitStatus;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubPost;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 모집 글이 바뀔 때 가입 신청 받기를 맞춘다. 시작하고 마감하는 때에 켜지고 꺼지는 것은 읽을 때 계산한다 */
@Component
@RequiredArgsConstructor
class ClubJoinSwitch {

  private final ClubMemberRepository clubMemberRepository;

  /** 기간을 정하거나 바꾼 뒤에 부른다. 직접 켜고 껐더라도 다시 모집 기간을 따라간다 */
  void follow(ClubPost post) {
    if (isCounted(post)) {
      boolean open = isOpen(post) || hasOtherOpen(post);
      clubMemberRepository.changeJoinClosedBy(post.getClubId(), open ? null : ClubJoinClosedBy.RECRUIT_END);
    }
  }

  /** 지우거나 숨기기 전에 부른다. 지금 상태를 남기고, 하나 남은 열린 모집이면 끈다 */
  void leave(ClubPost post) {
    if (isCounted(post)) {
      ClubJoinClosedBy closedBy = closedBy(post.getClubId());
      boolean last = isOpen(post) && !hasOtherOpen(post);
      clubMemberRepository.changeJoinClosedBy(post.getClubId(), closedBy == null && last ? ClubJoinClosedBy.RECRUIT_END : closedBy);
    }
  }

  /** 숨긴 글을 다시 보이기 전에 부른다. 열린 모집이면 켜고, 사람이 끈 것은 그대로 둔다 */
  void comeBack(ClubPost post) {
    if (post.getType() == ClubPostType.RECRUIT && post.getHiddenAt() != null) {
      ClubJoinClosedBy closedBy = closedBy(post.getClubId());
      clubMemberRepository.changeJoinClosedBy(post.getClubId(), closedBy == ClubJoinClosedBy.RECRUIT_END && isOpen(post) ? null : closedBy);
    }
  }

  private boolean isCounted(ClubPost post) {
    return post.getType() == ClubPostType.RECRUIT && post.getHiddenAt() == null;
  }

  private boolean isOpen(ClubPost post) {
    return post.getRecruitStatus() == RecruitStatus.OPEN;
  }

  private boolean hasOtherOpen(ClubPost post) {
    return clubMemberRepository.existsOtherOpenRecruit(post.getClubId(), post.getId());
  }

  private ClubJoinClosedBy closedBy(UUID clubId) {
    return clubMemberRepository.getJoinState(clubId).closedBy();
  }
}
