package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedMemberResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedProfileResponse;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedPostRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryRepository.StoryRow;
import com.twinfang.sejongcampus.friend.application.dto.response.FriendResponse;
import com.twinfang.sejongcampus.friend.core.FriendRelation;
import com.twinfang.sejongcampus.friend.infrastructure.repository.FriendRepository;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.core.AdmissionYear;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.member.core.Introduction;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class FeedProfileService {

  private final MemberService memberService;
  private final FriendRepository friendRepository;
  private final FeedPostRepository postRepository;
  private final StoryRepository storyRepository;

  /** 프로필을 공개하지 않은 학생도 이름과 사진은 보이고 소개만 뺀다 */
  public FeedProfileResponse getProfile(UUID memberId, UUID viewerId) {
    boolean mine = memberId.equals(viewerId);
    FriendRelation relation = mine ? FriendRelation.NONE : friendRepository.findReachable(viewerId, memberId).map(FriendResponse::relation)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    Member member = memberService.getMember(memberId);
    Introduction introduction = member.getIntroduction();
    boolean introduced = mine || introduction != null && introduction.published() && !member.isProfileHidden();
    List<StoryRow> stories = storyRepository.find(viewerId, memberId);
    return new FeedProfileResponse(
        new FeedMemberResponse(memberId, member.getName(), AdmissionYear.of(member.getStudentId()), member.getMajor(), member.getAvatar(), member.getPhotoUrl()),
        mine, relation, introduced ? introduction : null, introduced ? member.getInterests().stream().map(Interest::getLabel).toList() : List.of(),
        postRepository.count(memberId, viewerId), !stories.isEmpty(), stories.stream().allMatch(row -> row.story().seen()));
  }
}
