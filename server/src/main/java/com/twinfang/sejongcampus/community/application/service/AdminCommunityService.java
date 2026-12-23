package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.BoardRequest;
import com.twinfang.sejongcampus.community.application.dto.response.AdminBoardResponse;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse;
import com.twinfang.sejongcampus.community.application.dto.response.RestrictionResponse;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.core.ReportAction;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityBoardRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityReportRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityRestrictionRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityTargetRepository;
import java.util.HashSet;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class AdminCommunityService {

  private final CommunityBoardRepository boardRepository;
  private final CommunityTargetRepository targetRepository;
  private final CommunityReportRepository reportRepository;
  private final CommunityRestrictionRepository restrictionRepository;

  @Transactional(readOnly = true)
  public List<AdminBoardResponse> getBoards() {
    return boardRepository.findAll();
  }

  public UUID createBoard(BoardRequest request) {
    try {
      return boardRepository.create(request.name().strip(), request.description().strip());
    } catch (DuplicateKeyException e) {
      throw new CustomException(ErrorCode.BOARD_NAME_TAKEN);
    }
  }

  public void updateBoard(UUID boardId, BoardRequest request) {
    try {
      requireFound(boardRepository.update(boardId, request.name().strip(), request.description().strip()));
    } catch (DuplicateKeyException e) {
      throw new CustomException(ErrorCode.BOARD_NAME_TAKEN);
    }
  }

  public void setBoardHidden(UUID boardId, boolean hidden) {
    requireFound(boardRepository.setHidden(boardId, hidden));
  }

  // 다른 관리자가 그사이 게시판을 더하거나 지웠으면 순서가 꼬이지 않게 받지 않는다
  public void reorderBoards(List<UUID> boardIds) {
    List<UUID> current = boardRepository.findAll().stream().map(AdminBoardResponse::id).toList();
    if (boardIds.size() != current.size() || !new HashSet<>(boardIds).equals(new HashSet<>(current))) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "게시판이 그사이 바뀌었어요. 새로 고친 뒤 다시 옮겨 주세요.");
    }
    for (int i = 0; i < boardIds.size(); i++) {
      boardRepository.setOrder(boardIds.get(i), i + 1);
    }
  }

  // 글이 있으면 외래 키가 막는다. 지우는 동안 올라온 글도 놓치지 않는다
  public void deleteBoard(UUID boardId) {
    try {
      requireFound(boardRepository.delete(boardId));
    } catch (DataIntegrityViolationException e) {
      throw new CustomException(ErrorCode.BOARD_HAS_POSTS);
    }
  }

  @Transactional(readOnly = true)
  public Page<ReportedContentResponse> getReports(boolean open, int page, int size) {
    return reportRepository.find(open, PageRequest.of(page, size));
  }

  public void handleReport(CommunityTarget target, UUID id, ReportAction action, String adminName) {
    findAuthorStudentId(target, id);
    switch (action) {
      case HIDE -> targetRepository.setHidden(target, id, true);
      case RESTORE -> targetRepository.setHidden(target, id, false);
      case DISMISS -> {
      }
    }
    reportRepository.handle(target, id, adminName);
  }

  // 이미 이용 제한 중이면 앞의 것을 풀고 새 기한으로 다시 건다
  public void restrictAuthor(CommunityTarget target, UUID id, int days, String adminName) {
    String studentId = findAuthorStudentId(target, id);
    restrictionRepository.lift(studentId, adminName);
    restrictionRepository.create(studentId, days, adminName);
  }

  @Transactional(readOnly = true)
  public List<RestrictionResponse> getRestrictions() {
    return restrictionRepository.findActive();
  }

  public void liftRestriction(UUID restrictionId, String adminName) {
    String studentId = restrictionRepository.findStudentId(restrictionId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    restrictionRepository.lift(studentId, adminName);
  }

  private String findAuthorStudentId(CommunityTarget target, UUID id) {
    return targetRepository.findStudentId(target, id)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private void requireFound(boolean changed) {
    if (!changed) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }
}
