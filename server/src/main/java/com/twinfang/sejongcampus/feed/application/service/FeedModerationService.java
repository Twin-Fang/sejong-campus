package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.community.application.service.CommunityModerationService;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedReportRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository.Author;
import com.twinfang.sejongcampus.friend.infrastructure.repository.FriendRepository;
import com.twinfang.sejongcampus.official.application.service.OfficialAccountService;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class FeedModerationService {

  private final FeedAccess access;
  private final FeedReportRepository reportRepository;
  private final FriendRepository friendRepository;
  private final CommunityModerationService moderationService;
  private final OfficialAccountService officialAccountService;

  public void report(FeedTarget target, UUID id, UUID memberId, ReportRequest request) {
    access.requireOthers(target, id, memberId);
    reportRepository.create(target, id, memberId, request.reason(), request.detail() == null ? "" : request.detail().strip());
  }

  public void blockAuthor(FeedTarget target, UUID id, UUID memberId) {
    Author author = access.requireOthers(target, id, memberId);
    if (author.accountId() == null) {
      moderationService.block(memberId, author.memberId(), AuthorDisplay.FULL);
    } else {
      officialAccountService.block(author.accountId(), memberId);
    }
  }

  /** 프로필에서 차단한다 */
  public void blockMember(UUID blockedMemberId, UUID memberId) {
    if (friendRepository.findReachable(memberId, blockedMemberId).isEmpty()) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    moderationService.block(memberId, blockedMemberId, AuthorDisplay.FULL);
  }
}
