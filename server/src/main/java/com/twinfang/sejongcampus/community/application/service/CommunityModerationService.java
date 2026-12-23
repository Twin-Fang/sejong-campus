package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.ReportRequest;
import com.twinfang.sejongcampus.community.application.dto.response.BlockResponse;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityBlockRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityReportRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityTargetRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityTargetRepository.Author;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class CommunityModerationService {

  private final CommunityTargetRepository targetRepository;
  private final CommunityReportRepository reportRepository;
  private final CommunityBlockRepository blockRepository;

  public void report(CommunityTarget target, UUID id, UUID memberId, ReportRequest request) {
    findOtherAuthor(target, id, memberId);
    reportRepository.create(target, id, memberId, request.reason(), request.detail() == null ? "" : request.detail().strip());
  }

  public void block(CommunityTarget target, UUID id, UUID memberId) {
    Author author = findOtherAuthor(target, id, memberId);
    blockRepository.create(memberId, author.memberId(), author.display());
  }

  @Transactional(readOnly = true)
  public List<BlockResponse> getBlocks(UUID memberId) {
    return blockRepository.findAll(memberId);
  }

  public void unblock(UUID memberId, UUID blockId) {
    blockRepository.delete(memberId, blockId);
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
