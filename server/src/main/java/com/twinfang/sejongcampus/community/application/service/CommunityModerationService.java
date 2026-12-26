package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.community.application.dto.response.BlockResponse;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.core.MemberBlocked;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityBlockRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityReportRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityTargetRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityTargetRepository.Author;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialFollowRepository;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class CommunityModerationService {

  private final CommunityTargetRepository targetRepository;
  private final CommunityReportRepository reportRepository;
  private final CommunityBlockRepository blockRepository;
  private final OfficialFollowRepository officialFollowRepository;
  private final ApplicationEventPublisher eventPublisher;

  public void report(CommunityTarget target, UUID id, UUID memberId, ReportRequest request) {
    findOtherAuthor(target, id, memberId);
    reportRepository.create(target, id, memberId, request.reason(), request.detail() == null ? "" : request.detail().strip());
  }

  public void block(CommunityTarget target, UUID id, UUID memberId) {
    Author author = findOtherAuthor(target, id, memberId);
    block(memberId, author.memberId(), author.display());
  }

  /** 채팅과 친구처럼 상대를 이미 아는 서비스가 부른다 */
  public void block(UUID memberId, UUID blockedMemberId, AuthorDisplay display) {
    blockRepository.create(memberId, blockedMemberId, display);
    eventPublisher.publishEvent(new MemberBlocked(memberId, blockedMemberId, display));
  }

  /** 차단한 학생과 단체 */
  @Transactional(readOnly = true)
  public List<BlockResponse> getBlocks(UUID memberId) {
    return Stream.concat(blockRepository.findAll(memberId).stream(), officialFollowRepository.findBlocks(memberId).stream())
        .sorted(Comparator.comparing(BlockResponse::createdAt).reversed()).toList();
  }

  public void unblock(UUID memberId, UUID blockId) {
    blockRepository.delete(memberId, blockId);
    officialFollowRepository.deleteBlock(memberId, blockId);
  }

  private Author findOtherAuthor(CommunityTarget target, UUID id, UUID memberId) {
    Author author = targetRepository.findVisibleAuthor(target, id, memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (author.memberId().equals(memberId)) {
      throw new CustomException(ErrorCode.OWN_CONTENT);
    }
    return author;
  }
}
