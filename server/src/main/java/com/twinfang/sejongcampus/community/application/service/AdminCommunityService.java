package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.community.application.dto.request.BoardRequest;
import com.twinfang.sejongcampus.community.application.dto.response.AdminBoardResponse;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse;
import com.twinfang.sejongcampus.community.core.CommunityTarget;
import com.twinfang.sejongcampus.community.core.ReportAction;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityBoardRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityReportRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityTargetRepository.Written;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityTargetRepository;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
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
  private final FileService fileService;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public List<AdminBoardResponse> getBoards() {
    return boardRepository.findAll();
  }

  public UUID createBoard(BoardRequest request, String adminName) {
    try {
      UUID id = boardRepository.create(request.name().strip(), request.description().strip(), request.space(), topic(request));
      adminActionRepository.insert(adminName, AdminActionType.BOARD_CREATE, request.name().strip());
      return id;
    } catch (DuplicateKeyException e) {
      throw new CustomException(ErrorCode.BOARD_NAME_TAKEN);
    }
  }

  public void updateBoard(UUID boardId, BoardRequest request, String adminName) {
    try {
      requireFound(boardRepository.update(boardId, request.name().strip(), request.description().strip(), request.space(), topic(request)));
      adminActionRepository.insert(adminName, AdminActionType.BOARD_UPDATE, request.name().strip());
    } catch (DuplicateKeyException e) {
      throw new CustomException(ErrorCode.BOARD_NAME_TAKEN);
    }
  }

  public void setBoardHidden(UUID boardId, boolean hidden, String adminName) {
    requireFound(boardRepository.setHidden(boardId, hidden));
    adminActionRepository.insert(adminName, hidden ? AdminActionType.BOARD_HIDE : AdminActionType.BOARD_RESTORE, boardName(boardId));
  }

  // 다른 관리자가 그사이 게시판을 더하거나 지웠으면 순서가 꼬이지 않게 받지 않는다
  public void reorderBoards(List<UUID> boardIds, String adminName) {
    List<UUID> current = boardRepository.findAll().stream().map(AdminBoardResponse::id).toList();
    if (boardIds.size() != current.size() || !new HashSet<>(boardIds).equals(new HashSet<>(current))) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "게시판이 그사이 바뀌었어요. 새로 고친 뒤 다시 옮겨 주세요.");
    }
    for (int i = 0; i < boardIds.size(); i++) {
      boardRepository.setOrder(boardIds.get(i), i + 1);
    }
    adminActionRepository.insert(adminName, AdminActionType.BOARD_REORDER, "");
  }

  // 글이 있으면 외래 키가 막는다. 지우는 동안 올라온 글도 놓치지 않는다
  public void deleteBoard(UUID boardId, String adminName) {
    String name = boardName(boardId);
    try {
      requireFound(boardRepository.delete(boardId));
    } catch (DataIntegrityViolationException e) {
      throw new CustomException(ErrorCode.BOARD_HAS_POSTS);
    }
    adminActionRepository.insert(adminName, AdminActionType.BOARD_DELETE, name);
  }

  @Transactional(readOnly = true)
  public Page<ReportedContentResponse> getReports(boolean open, int page, int size) {
    Page<ReportedContentResponse> reports = reportRepository.find(open, PageRequest.of(page, size));
    List<UUID> ids = reports.stream().map(ReportedContentResponse::id).toList();
    Map<UUID, List<FileResponse>> files = fileService.findByTargets(FilePurpose.COMMUNITY_ATTACHMENT, ids);
    Map<UUID, List<FileResponse>> kept = fileService.findKept(ids);
    return reports.map(report -> report.withFiles((report.deletedAt() == null ? files : kept).getOrDefault(report.id(), List.of())));
  }

  public void handleReport(CommunityTarget target, UUID id, ReportAction action, String adminName) {
    Written written = targetRepository.findWritten(target, id).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    switch (action) {
      case HIDE -> targetRepository.setHidden(target, id, true);
      case RESTORE -> targetRepository.setHidden(target, id, false);
      case DISMISS -> {
      }
    }
    reportRepository.handle(target, id, adminName);
    // POST_HIDE, COMMENT_RESTORE, MARKET_DISMISS, GATHER_HIDE처럼 대상과 한 일을 이은 이름이다
    AdminActionType type = AdminActionType.valueOf((written.service() == null ? target.name() : written.service()) + "_" + action);
    adminActionRepository.insert(adminName, type, written.studentId(), written.title(), "GATHER".equals(written.service()) ? id : null);
  }

  @Transactional(readOnly = true)
  public StoredFile getFile(UUID postId, UUID fileId) {
    return fileService.getAttached(FilePurpose.COMMUNITY_ATTACHMENT, postId, fileId);
  }

  private String boardName(UUID boardId) {
    return boardRepository.findAll().stream().filter(board -> board.id().equals(boardId)).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND)).name();
  }

  private String topic(BoardRequest request) {
    return request.topic() == null || request.topic().isBlank() ? null : request.topic().strip();
  }

  private void requireFound(boolean changed) {
    if (!changed) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
  }
}
